// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:convert';
import 'dart:developer';

import 'package:http/http.dart' as http;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:slide_to_act/slide_to_act.dart';
import 'package:action_slider/action_slider.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/driver_startride_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:lottie/lottie.dart' as lottie;
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:url_launcher/url_launcher.dart';
import 'package:poolpal/api_code/cancel_rason_request_api_controller.dart';
import 'package:poolpal/api_code/coupon_payment_api_contoller.dart';
import 'package:poolpal/api_code/vihical_ride_cancel.dart';
import 'package:poolpal/api_code/vihical_midtrip_cancel.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/chat_code/chat_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/ride_completed_popup.dart';
import 'package:poolpal/common_code/ride_tracking_widget.dart';
import '../api_code/add_vehical_api_controller.dart';
import '../api_code/upcoming_request_controller.dart';
import '../api_code/driver_detail_api.dart';
import '../api_code/modual_calculate_api_controller.dart';
import '../api_code/vihical_calculate_api_controller.dart';
import '../api_code/vihical_driver_detail_api_controller.dart';
import '../api_code/vihical_ride_complete_order_api_controller.dart'
    show ridecompleterequestid;
import '../common_code/common_flow_screen.dart';
import '../common_code/ride_started_popup.dart';
import '../common_code/config.dart';
import '../services/customer_location_service.dart';
import '../widget/route_deviation_dialog.dart';
import '../timer_screen.dart';
import 'home_screen.dart';
import 'dart:async';
import 'dart:math' show sin, cos, asin, sqrt, atan2, pi, exp;
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:ui' as ui;
import 'package:geolocator/geolocator.dart';
import '../common_code/colore_screen.dart';
import 'map_screen.dart';
import 'my_ride_screen.dart';
import 'ride_complete_payment_screen.dart';
import 'ride_completed_details_screen.dart';

/// Public hook so NotificationService can open the chat sheet without
/// accessing the private _DriverDetailScreenState directly.
VoidCallback? driverDetailOpenChatSheet;

class DriverDetailScreen extends StatefulWidget {
  // final String d_id;
  // final String request_id;
  final double lat;
  final double long;
  // const DriverDetailScreen({super.key, required this.d_id, required this.request_id, required this.lat, required this.long});
  const DriverDetailScreen({super.key, required this.lat, required this.long});

  @override
  State<DriverDetailScreen> createState() => _DriverDetailScreenState();
}

// Route the customer back to the vehicle-selection screen (HomeScreen) after a
// driver cancel — including the offline-cancel path where the customer's app
// was backgrounded during the cancel and only learns about it on resume via
// the vehicle_driver_detail API returning a cancelled order row. The
// previously-chosen vehicle is auto-selected in HomeScreen.initState via the
// restartAfterDriverCancel flag. Falls back to the bottom-nav home if the
// pickup/drop globals are missing or the cached vehicle list is empty.
//
// Uses the rootNavigator's pushAndRemoveUntil rather than Get.offAll because
// Get.offAll only clears the GetX-managed route stack; if the user's path
// included Navigator.push routes (PickupDropPoint, the in-flight loading
// overlay, etc.), those would survive and the user would resurface on a
// stale screen ("Plan Your Ride" with stuck "Looking for rides…" overlay).
// pushAndRemoveUntil with `(_) => false` guarantees every prior route is
// disposed, including those pushed by Navigator.push.
// Re-entry guard. _refreshRide on resume and the BottomNav resume-check can
// both detect the same cancel within milliseconds — without this flag they'd
// each push a HomeScreen on top of the other.
bool _cancelRetryNavigating = false;

// Returns ("lat","lng") strings using the global cache, falling back to a
// fresh Geolocator fix when the globals are null/zero. Mid-trip cancel needs
// real coords; the globals can be stale or unset after a hot-restart into an
// active ride.
Future<(String, String)> _resolveCurrentCoords() async {
  double? lat = (lathomecurrent is num) ? (lathomecurrent as num).toDouble() : null;
  double? lng = (longhomecurrent is num) ? (longhomecurrent as num).toDouble() : null;
  if (lat == null || lng == null || lat == 0 || lng == 0) {
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 4),
      );
      lat = pos.latitude;
      lng = pos.longitude;
      lathomecurrent = lat;
      longhomecurrent = lng;
    } catch (_) {}
  }
  return (lat?.toString() ?? '', lng?.toString() ?? '');
}

void navigateAfterDriverCancel() {
  if (_cancelRetryNavigating) {
    debugPrint('🟠 [CancelRetry] navigateAfterDriverCancel SKIPPED — already in flight');
    return;
  }
  _cancelRetryNavigating = true;
  // Reset the guard a moment later so a subsequent unrelated cancel can still
  // route. The pushAndRemoveUntil will have replaced the stack by then.
  Future.delayed(const Duration(seconds: 2), () {
    _cancelRetryNavigating = false;
  });

  // Clear the request_id global so the resume-check memoization and any other
  // code paths reading it won't think there's still an active request.
  request_id = '';
  driver_id = '';

  final hasLocations = latitudepick != 0 &&
      longitudepick != 0 &&
      latitudedrop != 0 &&
      longitudedrop != 0;
  final hasVehicleList = Get.isRegistered<Modual_CalculateController>() &&
      (Get.find<Modual_CalculateController>()
                  .modualCalculateApiModel
                  ?.caldriver
                  ?.isNotEmpty ==
              true);

  debugPrint(
      '🟠 [CancelRetry] navigateAfterDriverCancel ENTER hasLocations=$hasLocations '
      '(picks=$latitudepick,$longitudepick drop=$latitudedrop,$longitudedrop) '
      'hasVehicleList=$hasVehicleList');

  Widget destination;
  if (hasLocations && hasVehicleList) {
    restartAfterDriverCancel = true;
    debugPrint(
        '🟠 [CancelRetry] → routing to HomeScreen (vehicle preselected via restartAfterDriverCancel)');
    destination = HomeScreen(
      latpic: latitudepick,
      longpic: longitudepick,
      latdrop: latitudedrop,
      longdrop: longitudedrop,
      destinationlat: destinationlat,
    );
  } else {
    debugPrint(
        '🟠 [CancelRetry] → fallback to BottomNavBarScreen (preconditions not met)');
    destination = BottomNavBarScreen(selectvihical: false);
  }

  final ctx = Get.context;
  if (ctx != null) {
    debugPrint('🟠 [CancelRetry] using rootNavigator.pushAndRemoveUntil');
    Navigator.of(ctx, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => destination),
      (route) => false,
    );
  } else {
    debugPrint('🟠 [CancelRetry] Get.context is null — falling back to Get.offAll');
    Get.offAll(() => destination);
  }
}

// Status codes from tbl_order_vehicle that indicate the ride is no longer
// active and the customer should be routed back to the vehicle picker.
// '4' = driver cancelled after accept, '9' = driver rejected at request stage.
bool isCancelledStatus(dynamic raw) {
  final s = raw?.toString().trim() ?? '';
  return s == '4' || s == '9';
}

class _DriverDetailScreenState extends State<DriverDetailScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  /// Registered when this screen is active so the notification service can
  /// open chat as a bottom sheet instead of a full-screen push.
  static VoidCallback? openChatSheet;

  GlobalDriverAcceptClass globalDriverAcceptClass =
      Get.put(GlobalDriverAcceptClass());

  Map<MarkerId, Marker> markers = {};
  Map<PolylineId, Polyline> polylines = {};

  // Customer live-location sharing now runs in a background-service isolate
  // (see lib/services/customer_location_service.dart) so it survives
  // swipe-away/terminated state. No in-screen GPS subscription needed —
  // the screen only fires start/stop signals.

  // True once the static pickup-pin marker has been added. Prevents
  // _addMarker from async-decoding assets/pickup.png on every socket packet.
  bool _pickupMarkerAdded = false;
  PolylinePoints polylinePoints = PolylinePoints();
  Set<Circle> _proximityCircles = {};

  // Cache driver marker icon bytes — only download once per URL.
  // Two sizes: a normal one for 2D and a larger one for 3D nav view so the
  // driver marker reads clearly against the tilted ground.
  Uint8List? _cachedDriverIconBytes;
  Uint8List? _cachedDriverIconBytes3D;
  String _cachedDriverIconUrl = '';
  // Marker pixel sizes — kept identical to the driver app's
  // _carIconSize2D / _carIconSize3D so the customer sees the same
  // visual weight the driver does. Bigger 3D icon reads clearly
  // against the tilted ground plane.
  static const int _driverIconSize2D = 120;
  static const int _driverIconSize3D = 220;
  Uint8List? get _activeDriverIconBytes =>
      _is3DMode ? _cachedDriverIconBytes3D : _cachedDriverIconBytes;

  // Cached BitmapDescriptors so _updateMarkerFast doesn't PNG-decode
  // the icon bytes on every single animation frame. Each descriptor is
  // built once from the corresponding bytes and reused until the bytes
  // are swapped (e.g. vehicle type change, 2D↔3D toggle loads new bytes).
  BitmapDescriptor? _cachedDriverBitmap2D;
  BitmapDescriptor? _cachedDriverBitmap3D;
  // Identity of the bytes used to build the cached descriptor — if the
  // underlying Uint8List is replaced, we rebuild the descriptor.
  int? _cachedDriverBitmap2DHash;
  int? _cachedDriverBitmap3DHash;

  bool expandMore = true;
  int? _selectedTipAmount;

  // Socket-driven status — overrides stale API model value
  // "1" = on the way, "2" = arrived, "3" / otpstatus = heading to destination
  String _socketStatus = "";

  // Stable key keeps TimerScreen alive across parent rebuilds
  final GlobalKey _timerKey = GlobalKey();
  // Notifier so _buildArrivedBanner can self-update when extraststus changes
  final ValueNotifier<int> _arrivedBannerVersion = ValueNotifier(0);
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  double _sheetSize = 0.22;
  // Notifier to force DraggableScrollableSheet content to rebuild on socket updates
  final ValueNotifier<int> _sheetVersion = ValueNotifier(0);
  bool _rideStartedPopupShown = false;
  bool _socketListenersRegistered = false;
  bool _isRefreshing = false;
  bool _rideEndNavigated = false; // prevents double navigation on ride end
  String _liveGoogleMapsUrl = ''; // Live Google Maps URL from socket
  String _liveEtaText = ''; // Live ETA text from server (e.g. "7 mins")
  String _liveDistanceText = ''; // Live distance text (e.g. "2.3 km")
  String _liveEtaMin = ''; // Live ETA minutes (driver to pickup/drop)
  double _liveDistanceKm = 0; // Live distance km (driver to pickup/drop)
  double? _driverHeading; // Last known driver heading from socket
  bool _etaHasTrafficData =
      false; // true once a Google Distance Matrix ETA has been applied

  // Mirrors driver app's map_ride_screen.dart _isZeroish so both apps treat a
  // backend "0 m" / "0 min" / "0 km" payload identically — keep the last
  // non-zero value instead of overwriting (prevents customer showing 0m/0min
  // while driver still shows 1m/1min for the same instant).
  bool _isZeroish(String? value) {
    if (value == null) return true;
    final v = value.trim();
    if (v.isEmpty) return true;
    final numericOnly = v.replaceAll(RegExp(r'[a-zA-Z ]'), '');
    final asNum = double.tryParse(numericOnly);
    if (asNum != null && asNum == 0) return true;
    return v == '0' || v == '0.0' || v == '0 km' || v == '0 min';
  }
  bool _is3DMode = false;
  bool _userPanned = false;

  // Chat auto-open state. When the driver sends a chat message, the
  // server emits New_Chat$customerId on the shared socket. We catch
  // that and pop the chat screen as a bottom sheet so the customer
  // can reply without leaving the ride map. Mirrors the behaviour the
  // driver app has when the customer sends a message.
  bool _chatSheetOpen = false;
  bool _chatListenerRegistered = false;
  // Google Maps Navigation-style camera follow state.
  //   - _hasFramedPickupDrop: we only do the wide "show pickup + drop + driver"
  //     bounds-fit ONCE at the start of each phase (pickup / drop). After
  //     that the camera glues to the driver at a constant zoom so the map
  //     doesn't zoom in/out every time a fix arrives (which is what made
  //     slow driver movement look glitchy).
  //   - _followZoomLevel: constant follow zoom — matches Google Maps Nav
  //     default for driving (~16-17 in 2D, 18 in 3D).
  bool _hasFramedPickupDrop = false;
  static const double _followZoomLevel2D = 16.5;
  static const double _followZoomLevel3D = 18.0;

  // ──────────────────────── Camera navigation state ─────────────────────
  //
  // Ported from the driver app's nav loop so the customer's view of the
  // driver matches the driver's own view: adaptive zoom/tilt based on
  // speed and turn-rate, smoothed every tick with exponential low-pass,
  // lookahead target so the driver sits at the lower-third of the screen
  // instead of dead-center, and final-approach zoom-in within 200 m of
  // the next destination.

  // Target camera params — updated on each socket packet inside
  // _animateDriverTo (which knows speed, headingDelta, and the active
  // destination). The animation tick smooths toward these targets.
  double _navZoomTarget = 17.0;
  double _navTiltTarget = 45.0;

  // Current (actually rendered) camera params — eased toward the
  // targets every animation tick.
  double _navZoom = 17.0;
  double _navTilt = 45.0;
  double _navHeading = 0.0;

  // Time constants (seconds) for the exponential low-pass smoother.
  // Same values as the driver app — these feel close to
  // google_navigation_flutter on a mid-range phone.
  // Slow down zoom/tilt transitions significantly. The default 0.6 s tau
  // caused visible zoom pumping when consecutive packets had slightly
  // different derived velocities (e.g. one late packet → low velocity →
  // tier 19, next normal packet → tier 17). With a 3 s zoom tau the
  // camera eases over ~10 s between tiers — imperceptible to the user.
  static const double _camZoomTau = 3.0;
  static const double _camTiltTau = 2.5;
  static const double _camBearingTau = 0.35;
  // Time constant for the marker's bearing smoother. A little tighter than
  // the camera so the car visibly reacts first and the map follows.
  static const double _markerBearingTau = 0.25;
  // Smoothed marker bearing — tracks `_routeAheadBearing` (or the packet
  // bearing when off-route). Updated every animation tick so the car
  // rotates through curves instead of stepping between polyline segments.
  double _markerRenderBearing = 0.0;
  int? _lastMarkerFrameMicros;

  // Frame-to-frame dt tracking for the smoother.
  int? _lastCamFrameMicros;
  // moveCamera throttle counter — we apply on every other tick (~30 Hz)
  // so the platform channel doesn't get hammered at 60 Hz.
  int _camApplyCount = 0;

  // Velocity (m/s) computed from the last two socket packets, used by
  // the camera tier selection. Stored separately from the prediction
  // velocity so it remains consistent even when prediction is skipped
  // at low speed.
  double _lastVelocityMps = 0;
  // Smoothed (EMA) velocity used by the camera tier picker. Raw packet
  // velocity is too jittery — a single late packet or a brief speed
  // dip drops the value below the highway threshold and the camera
  // never zooms out. The EMA absorbs that noise so the tier reflects
  // the trend, not single-packet noise.
  double _emaVelocityMps = 0;
  // Last bearing the camera tier saw, so we can detect a turn the same
  // way the driver app does (|new - prev| > 25°).
  double _lastTierBearing = 0;

  // Standstill freeze. When the driver hasn't moved more than a couple
  // of meters between consecutive packets, we treat them as parked and:
  //   1) Stop pumping the position tween so the marker doesn't shake
  //      around the GPS noise vector at high zoom.
  //   2) Stop changing the camera zoom/tilt tier so the map doesn't
  //      ramp up to the close-in tier just because the driver paused
  //      at a light.
  // Both effects clear the moment the driver moves further than the
  // freeze radius from the locked-in position.
  // Standstill hysteresis — two separate thresholds so the freeze doesn't
  // toggle rapidly when the Kalman-filtered packets hover near the boundary.
  //   Enter standstill: driver moved < _standstillEnterM since last packet.
  //   Exit  standstill: driver moved > _standstillExitM from frozen position.
  // The large exit radius means a slow-moving driver (e.g. crawling in traffic)
  // has to actually displace the marker a visible amount before we unfreeze,
  // eliminating the stop-start jitter at very low speed.
  static const double _standstillEnterM = 8.0;
  static const double _standstillExitM = 15.0;
  bool _isStandstill = false;
  double _frozenLat = 0;
  double _frozenLng = 0;

  // Raw GPS history for the oscillation pre-filter. We keep the last 4
  // raw (un-Kalman-filtered) positions so we can detect A-B-A multipath
  // bounce: device GPS locks onto two (or three) ghost satellite fixes
  // and alternates between them even though the driver isn't moving.
  // Detected as: current raw ≈ 2-packets-ago raw, but far from 1-packet-ago.
  final List<LatLng> _rawGpsHistory = [];
  static const int _rawGpsHistLen = 4;

  // --- Smooth marker interpolation (google_navigation_flutter style) ---
  // An AnimationController drives a lat/lng/bearing tween between two
  // consecutive socket points so the marker slides instead of teleporting.
  AnimationController? _markerAnimController;
  double _animFromLat = 0, _animFromLng = 0, _animFromBearing = 0;
  double _animToLat = 0, _animToLng = 0, _animToBearing = 0;
  // Current interpolated values — mirror these into livelat/livelong/_driverHeading
  double _interpLat = 0, _interpLng = 0, _interpBearing = 0;
  bool _hasFirstFix = false;
  // Timestamp of the last V_Driver_Location packet — used to measure the
  // real socket cadence so the tween duration matches it and the marker
  // never sits still between updates.
  int _lastFixEpochMs = 0;
  // Smoothed estimate of the inter-packet interval in ms (EMA). Seeded with
  // a conservative 4000 ms and rapidly converges to real cadence.
  double _avgFixIntervalMs = 4000;

  // The previous packet's REPORTED position (the raw socket-reported lat/lng,
  // not the interpolated marker position). Used to compute the velocity
  // between the last two real packets so we can predict where the driver
  // will be by the time the next packet arrives — Google Maps navigation
  // style dead-reckoning extrapolation.
  double _lastReportedLat = 0;
  double _lastReportedLng = 0;
  bool _hasLastReported = false;

  // ── 2D Constant-Velocity Kalman Filter ──────────────────────────────────
  //
  // Each axis (lat, lon) is an independent 2-state system:
  //   state  = [position (°), velocity (°/s)]
  //   F      = [[1, dt], [0, 1]]        (constant-velocity transition)
  //   H      = [1, 0]                   (we only measure position)
  //
  // Unlike the old scalar filter (Q=200 → gain ≈ 0.976, almost no smoothing),
  // this model tracks velocity explicitly so:
  //   • At standstill the estimated velocity stays near zero → the position
  //     estimate barely moves between packets → GPS jitter is suppressed.
  //   • While driving the filter predicts the next position from velocity →
  //     the marker stays responsive without needing a high gain.
  //
  // Tuning:
  //   σ_a = 1.5 m/s²  — vehicle acceleration noise (normal city driving).
  //           Increase toward 3.0 if the driver takes sharp turns/lane changes.
  //   σ_pos = 10 m    — GPS measurement noise (urban canyon, road-snap error).
  //           Increase toward 20 m if packets arrive with large lateral jumps.

  // Acceleration noise σ_a (m/s²).
  // Lower value = more smoothing, less lag on smooth drives.
  // Was 1.5 — at 4 s cadence that gave Q_pp ≈ R → K ≈ 0.95 (no filtering).
  // At 0.5: Q_pp ≈ 0.16 × R → K converges to ~0.29 (meaningful smoothing).
  static const double _kfSigmaA = 0.5;
  // GPS position measurement noise σ_pos (m)
  static const double _kfSigmaPos = 10.0;
  // Scale factor: degrees → metres (1° lat ≈ 111 000 m, accurate to ±0.5%)
  static const double _kfDegPerM = 1.0 / 111000.0;
  // Measurement noise variance in degrees² (precomputed)
  static final double _kfRcv =
      (_kfSigmaPos * _kfDegPerM) * (_kfSigmaPos * _kfDegPerM);

  // State — null until first packet arrives
  double? _kfLat;
  double _kfVLat = 0; // latitude velocity (°/s)
  double? _kfLon;
  double _kfVLon = 0; // longitude velocity (°/s)

  // 2×2 symmetric covariance per axis, stored as [Ppp, Ppv, Pvv]
  // (Pvp = Ppv by symmetry)
  double _kfPppLat = 0, _kfPpvLat = 0, _kfPvvLat = 0;
  double _kfPppLon = 0, _kfPpvLon = 0, _kfPvvLon = 0;

  DateTime? _kfLastAt;

  /// Kalman-smooth a raw server position. Returns the filtered [LatLng].
  LatLng _kalmanFilter(double rawLat, double rawLon) {
    final now = DateTime.now();
    final double dt = (_kfLastAt != null)
        ? now.difference(_kfLastAt!).inMilliseconds / 1000.0
        : 0.0;
    _kfLastAt = now;

    // Bootstrap: seed state from the first packet.
    if (_kfLat == null) {
      _kfLat = rawLat;  _kfVLat = 0;
      _kfLon = rawLon;  _kfVLon = 0;
      _kfPppLat = _kfRcv; _kfPpvLat = 0; _kfPvvLat = 1e-12;
      _kfPppLon = _kfRcv; _kfPpvLon = 0; _kfPvvLon = 1e-12;
      return LatLng(rawLat, rawLon);
    }

    // Clamp wild dt gaps (e.g. app coming back from background).
    final double dtC = dt.clamp(0.0, 10.0);
    final double dt2 = dtC * dtC;
    final double dt3 = dt2 * dtC;
    final double dt4 = dt3 * dtC;

    // Process noise Q (white-noise acceleration model):
    //   Q_pp = σ_a² · dt⁴/4,  Q_pv = σ_a² · dt³/2,  Q_vv = σ_a² · dt²
    final double sigADeg = _kfSigmaA * _kfDegPerM;
    final double sa2 = sigADeg * sigADeg;
    final double Qpp = sa2 * dt4 / 4.0;
    final double Qpv = sa2 * dt3 / 2.0;
    final double Qvv = sa2 * dt2;

    // ── Prediction step (lat) ───────────────────────────────────────────────
    final double latPred  = _kfLat! + _kfVLat * dtC;
    final double vLatPred = _kfVLat;
    // P_pred = F·P·Fᵀ + Q  (F = [[1,dt],[0,1]])
    final double pppLatP = _kfPppLat + 2*dtC*_kfPpvLat + dt2*_kfPvvLat + Qpp;
    final double ppvLatP = _kfPpvLat + dtC*_kfPvvLat   + Qpv;
    final double pvvLatP = _kfPvvLat + Qvv;

    // ── Prediction step (lon) ───────────────────────────────────────────────
    final double lonPred  = _kfLon! + _kfVLon * dtC;
    final double vLonPred = _kfVLon;
    final double pppLonP = _kfPppLon + 2*dtC*_kfPpvLon + dt2*_kfPvvLon + Qpp;
    final double ppvLonP = _kfPpvLon + dtC*_kfPvvLon   + Qpv;
    final double pvvLonP = _kfPvvLon + Qvv;

    // ── Update step (lat) — measurement = raw latitude ──────────────────────
    // S = H·P_pred·Hᵀ + R = Ppp_pred + R
    // K = P_pred·Hᵀ / S  →  K_pos = Ppp/S, K_vel = Ppv/S
    final double Slat  = pppLatP + _kfRcv;
    final double KpLat = pppLatP / Slat;
    final double KvLat = ppvLatP / Slat;
    final double rLat  = rawLat - latPred; // innovation
    _kfLat  = latPred  + KpLat * rLat;
    _kfVLat = vLatPred + KvLat * rLat;
    _kfPppLat = (1 - KpLat) * pppLatP;
    _kfPpvLat = (1 - KpLat) * ppvLatP;
    _kfPvvLat = pvvLatP - KvLat * ppvLatP;

    // ── Update step (lon) ───────────────────────────────────────────────────
    final double Slon  = pppLonP + _kfRcv;
    final double KpLon = pppLonP / Slon;
    final double KvLon = ppvLonP / Slon;
    final double rLon  = rawLon - lonPred;
    _kfLon  = lonPred  + KpLon * rLon;
    _kfVLon = vLonPred + KvLon * rLon;
    _kfPppLon = (1 - KpLon) * pppLonP;
    _kfPpvLon = (1 - KpLon) * ppvLonP;
    _kfPvvLon = pvvLonP - KvLon * ppvLonP;

    return LatLng(_kfLat!, _kfLon!);
  }

  // Bearing has its OWN fixed-duration tween, decoupled from the position
  // tween. Position tweens take ~5 s (one full packet interval, sized to
  // outlast jitter and avoid freezes). Bearing tweens take 700 ms because
  // a real driver can fully rotate to a new heading in under a second —
  // forcing bearing into the same 5 s tween as position made the marker
  // (and the camera tracking it) feel like it took forever to face a new
  // direction after a turn.
  static const int _kBearingTweenMs = 700;
  int _bearingTweenStartedAtMs = 0;

  // Full route polyline (decoded from Directions API). The visible polyline
  // is the sub-list from the nearest-to-driver index to the end; as the
  // marker moves, we trim from the front, which looks like a smooth shrink
  // instead of the old "clear + refetch" flicker.
  List<LatLng> _fullRoutePoints = [];
  // Default to the Google-nav blue (#4285F4). Kept in sync with _navBlue
  // below — using a literal because Dart field initializers can't refer
  // to static consts defined later in the same class.
  Color _routePolylineColor = const Color(0xFF4285F4);
  int _routeNearestIndex = 0; // last known nearest segment on the route

  // Snap-to-route state. Populated by _trimRouteToDriver every tick:
  //   _snappedProj      — the driver's perpendicular projection onto the
  //                        nearest polyline segment.
  //   _snappedDistMeters — meters from the raw driver position to that
  //                        projection. Used to gate whether to render the
  //                        marker at the snapped point or the raw point.
  // The marker uses the snapped position when within _snapEnterMeters,
  // and releases at _snapExitMeters (hysteresis), eliminating the small
  // visible offset between the driver's GPS point and the polyline.
  LatLng? _snappedProj;
  double _snappedDistMeters = double.infinity;
  // Hysteresis thresholds: enter snap at 20 m, exit at 30 m.
  // A single threshold (25 m) causes the marker to oscillate between the
  // snapped road position and the raw GPS position when the driver hovers
  // near that boundary — the two positions can be 5–15 m apart, which
  // looks like jitter even when the underlying GPS is perfectly smooth.
  static const double _snapEnterMeters = 20.0;
  static const double _snapExitMeters = 30.0;
  bool _isOnRoute = false;
  // Bearing of the road ahead of the driver, averaged over a short
  // lookahead window along the polyline. This is what rotates the 3D
  // camera so the route always points "up" through turns, mirroring how
  // the driver app (and Google Maps) show navigation. `null` when we
  // can't compute a reliable route-ahead bearing (off-route, no route
  // loaded, or near the end of the polyline).
  double? _routeAheadBearing;
  // Meters of polyline ahead of the snapped point to average when
  // computing _routeAheadBearing. ~60 m keeps the camera pointed
  // through the next curve without lagging on long straights.
  static const double _routeLookaheadMeters = 60.0;
  // Which phase the cached polyline was fetched for: "pickup" (driver→pickup)
  // or "drop" (driver→drop). Used to invalidate the cache on phase change so
  // we don't keep trimming the pickup route after the ride has started.
  String _routePhase = '';
  // Reroute guard state.
  //   - _offRouteStrikes: consecutive fixes where the driver was >50m from
  //     the cached polyline. We only reroute after 2 consecutive strikes to
  //     prevent a single noisy GPS fix (tunnel, urban canyon) from firing
  //     the Directions API spuriously.
  //   - _lastRerouteEpochMs: hard throttle so rapid strays can't spam the
  //     Directions API. 10 s minimum between reroutes.
  //   - _rerouteInFlight: coalesce — ignore new off-route triggers while a
  //     Directions request is already running for the current stray.
  int _offRouteStrikes = 0;
  int _lastRerouteEpochMs = 0;
  bool _rerouteInFlight = false;
  static const double _offRouteThresholdMeters = 50.0;
  static const int _offRouteStrikesRequired = 2;
  static const int _minRerouteIntervalMs = 10000;

  // Nav HUD state
  String _navManeuver = '';
  String _navInstruction = '';
  double _navDistanceM = 0.0;
  List<Map<String, dynamic>> _navSteps = [];

  // Pulse animation for status banners
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  // Slide-up animation for bottom panel state transitions
  late AnimationController _slideController;
  late Animation<Offset> _slideAnim;
  // Ripple animation — shown on map when driver is nearby
  late AnimationController _rippleController;
  late Animation<double> _rippleAnim;
  // Periodic redraw timer for polylines
  Timer? _routeRefreshTimer;
  static const int _outerProximityMeters = 300;
  static const int _innerProximityMeters = 150;
  // True once we've triggered the "nearby" haptic so it only fires once
  bool _nearbyHapticFired = false;
  // True once we've triggered the "arrived" haptic so it only fires once
  bool _arrivedHapticFired = false;

  CancelRasonRequestApiController cancelRasonRequestApiController =
      Get.put(CancelRasonRequestApiController());
  VihicalCancelRideApiController vihicalCancelRideApiController =
      Get.put(VihicalCancelRideApiController());
  VihicalMidtripCancelApiController vihicalMidtripCancelApiController =
      Get.put(VihicalMidtripCancelApiController());
  // cancelRasonRequestApiController.cancelreasonApi(context);
  String cancel_id = "";
  bool switchValue = false;
  int payment = 0;
  String selectedOption = "";
  String selectBoring = "";

  PaymentGetApiController paymentGetApiController = Get.find();

  GoogleMapController? _mapController;
  void _onMapCreated(GoogleMapController controller) async {
    _mapController = controller;
    // The 600ms / 800ms timers in _connectSocket fire relative to initState,
    // which is before the map is rendered. If they already expired while
    // _mapController was still null, kick them off now that the controller
    // is ready.
    if (!_hasFramedPickupDrop) {
      _fitBoundsToShowPickupAndDrop();
    }
    if (_fullRoutePoints.isEmpty) {
      _drawRoute();
    }
  }

  void _fitBoundsToShowPickupAndDrop() {
    if (!mounted || _mapController == null) return;
    if (_is3DMode) return; // in 3D mode camera is driven by _followDriverCamera
    if (_userPanned) return; // respect the user's pan
    // Only frame once per phase. Subsequent socket fixes should just pan the
    // camera at constant zoom via _onMarkerAnimTick — not re-fit bounds
    // every 3-5 seconds, which was causing the zoom-in/zoom-out glitch
    // when the driver was barely moving.
    if (_hasFramedPickupDrop) return;
    final pickup = LatLng(widget.lat, widget.long);
    final drop = LatLng(latitudedrop, longitudedrop);
    final driver = LatLng(livelat, livelong);

    List<LatLng> points = [];

    // Check if ride has started (timervarable is true when status == "5" or "6")
    // When ride started: show driver to drop
    // Before ride started: show driver to pickup
    if (timervarable) {
      // Ride started - show driver to drop location
      if (livelat != 0 && livelong != 0) {
        points.add(driver);
      }
      if (latitudedrop != 0 && longitudedrop != 0) {
        points.add(drop);
      }
    } else {
      // Driver coming to pickup - show driver to pickup location
      if (livelat != 0 && livelong != 0) {
        points.add(driver);
      }
      points.add(pickup);
    }

    if (points.length > 1) {
      // Calculate bounds from all points
      double minLat =
          points.map((p) => p.latitude).reduce((a, b) => a < b ? a : b);
      double maxLat =
          points.map((p) => p.latitude).reduce((a, b) => a > b ? a : b);
      double minLng =
          points.map((p) => p.longitude).reduce((a, b) => a < b ? a : b);
      double maxLng =
          points.map((p) => p.longitude).reduce((a, b) => a > b ? a : b);

      // Add small margin to bounds for tighter zoom
      double latMargin = (maxLat - minLat) * 0.12;
      double lngMargin = (maxLng - minLng) * 0.12;

      // Ensure minimum margin for close points
      if (latMargin < 0.002) latMargin = 0.002;
      if (lngMargin < 0.002) lngMargin = 0.002;

      final bounds = LatLngBounds(
        southwest: LatLng(minLat - latMargin, minLng - lngMargin),
        northeast: LatLng(maxLat + latMargin, maxLng + lngMargin),
      );
      try {
        _mapController!.animateCamera(
          CameraUpdate.newLatLngBounds(bounds, 40),
        );
      } catch (_) {}
    } else if (points.length == 1) {
      try {
        _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(points.first, _followZoomLevel2D),
        );
      } catch (_) {}
    } else {
      try {
        _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(pickup, _followZoomLevel2D),
        );
      } catch (_) {}
    }
    // Mark as framed so subsequent fixes don't re-fit — the camera will
    // just pan at constant zoom, Google Maps Nav style.
    _hasFramedPickupDrop = true;
  }

  Future<Uint8List> getImages(String path, int width) async {
    ByteData data = await rootBundle.load(path);
    ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List(),
        targetHeight: width);
    ui.FrameInfo fi = await codec.getNextFrame();
    return (await fi.image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
  }

  _addMarker(LatLng position, String id, BitmapDescriptor descriptor) async {
    final Uint8List markIcon = await getImages("assets/pickup.png", 80);
    MarkerId markerId = MarkerId(id);
    Marker marker = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(markIcon),
      position: position,
      onTap: () {
        showDialog(
          barrierColor: Colors.transparent,
          context: context,
          builder: (context) {
            return StatefulBuilder(
              builder: (context, setState) {
                return Dialog(
                  alignment: const Alignment(0, -0.25),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 0,
                  child: Container(
                    width: 50,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      color: Colors.white,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "${picktitle == "" ? addresspickup : picktitle}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            letterSpacing: -0.55,
                            height: 1.02,
                            color: Colors.black,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
    markers[markerId] = marker;
    if (id == "origin") _pickupMarkerAdded = true;
  }

  _addDropMarker(LatLng position) async {
    final Uint8List markIcon = await getImages(
      "assets/drop.png",
      80,
    );
    MarkerId markerId = const MarkerId("drop");
    Marker marker = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(markIcon),
      position: position,
      onTap: () {
        showDialog(
          barrierColor: Colors.transparent,
          context: context,
          builder: (context) {
            return StatefulBuilder(
              builder: (context, setState) {
                return Dialog(
                  alignment: const Alignment(0, -0.25),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 0,
                  child: Container(
                    width: 50,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      color: Colors.white,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          droptitle.isNotEmpty
                              ? droptitle
                              : (dropsubtitle.isNotEmpty
                                  ? dropsubtitle
                                  : dropcontroller.text.isNotEmpty
                                      ? dropcontroller.text
                                      : "Destination".tr),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            letterSpacing: -0.55,
                            height: 1.02,
                            color: Colors.black,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
    markers[markerId] = marker;
    if (mounted) setState(() {});
  }

  Future<Uint8List> resizeImage(Uint8List data,
      {required int targetWidth, required int targetHeight}) async {
    // Decode the image
    final ui.Codec codec = await ui.instantiateImageCodec(data);
    final ui.FrameInfo frameInfo = await codec.getNextFrame();

    // Original dimensions
    final int originalWidth = frameInfo.image.width;
    final int originalHeight = frameInfo.image.height;

    // Calculate the aspect ratio
    final double aspectRatio = originalWidth / originalHeight;

    // Determine the dimensions to maintain the aspect ratio
    int resizedWidth, resizedHeight;
    if (originalWidth > originalHeight) {
      resizedWidth = targetWidth;
      resizedHeight = (targetWidth / aspectRatio).round();
    } else {
      resizedHeight = targetHeight;
      resizedWidth = (targetHeight * aspectRatio).round();
    }

    // Resize image
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    final Size size = Size(resizedWidth.toDouble(), resizedHeight.toDouble());
    final Rect rect = Rect.fromLTWH(0.0, 0.0, size.width, size.height);

    // Paint image
    final Paint paint = Paint()..isAntiAlias = true;
    canvas.drawImageRect(
        frameInfo.image,
        Rect.fromLTWH(
            0.0, 0.0, originalWidth.toDouble(), originalHeight.toDouble()),
        rect,
        paint);

    final ui.Image resizedImage =
        await recorder.endRecording().toImage(resizedWidth, resizedHeight);

    final ByteData? resizedByteData =
        await resizedImage.toByteData(format: ImageByteFormat.png);
    return resizedByteData!.buffer.asUint8List();
  }

  Future<Uint8List> getNetworkImage(String path,
      {int targetWidth = 180, int targetHeight = 180}) async {
    try {
      final completer = Completer<ImageInfo>();
      var image = NetworkImage(path);
      image.resolve(const ImageConfiguration()).addListener(
            ImageStreamListener(
              (info, _) => completer.complete(info),
              onError: (e, _) {
                if (!completer.isCompleted) {
                  completer.completeError(e);
                }
              },
            ),
          );
      final ImageInfo imageInfo = await completer.future;

      final ByteData? byteData = await imageInfo.image.toByteData(
        format: ImageByteFormat.png,
      );

      Uint8List resizedImage = await resizeImage(
          Uint8List.view(byteData!.buffer),
          targetWidth: targetWidth,
          targetHeight: targetHeight);
      return resizedImage;
    } catch (e) {
      debugPrint('[socket] getNetworkImage error for $path: $e');
      // Return a 1x1 transparent PNG as fallback
      return Uint8List.fromList([
        137,
        80,
        78,
        71,
        13,
        10,
        26,
        10,
        0,
        0,
        0,
        13,
        73,
        72,
        68,
        82,
        0,
        0,
        0,
        1,
        0,
        0,
        0,
        1,
        8,
        6,
        0,
        0,
        0,
        31,
        21,
        196,
        137,
        0,
        0,
        0,
        10,
        73,
        68,
        65,
        84,
        120,
        156,
        98,
        0,
        0,
        0,
        2,
        0,
        1,
        226,
        33,
        188,
        51,
        0,
        0,
        0,
        0,
        73,
        69,
        78,
        68,
        174,
        66,
        96,
        130
      ]);
    }
  }

  // Shortest signed-angle delta in degrees (handles 359->1 wrap).
  double _shortestBearingDelta(double from, double to) {
    final diff = ((to - from + 540) % 360) - 180;
    return diff;
  }

  // 3D-only anti-wobble: if consecutive socket packets report positions
  // less than this far apart, we treat the driver as effectively stationary
  // and do NOT update the marker bearing — even if the server reports a
  // new heading. The server occasionally sends drift-derived headings at
  // standstill that jitter by tens of degrees, and the tilted 3D camera
  // makes those rotations visually obvious as left/right wobble. 2D mode
  // is not visually sensitive to this, so the gate is bypassed in 2D.
  static const double _headingFreezeDistanceM3D = 2.5;

  // Haversine in meters between two points, for the anti-wobble gate.
  double _metersBetween(double lat1, double lng1, double lat2, double lng2) {
    const double r = 6371000.0;
    final double dLat = (lat2 - lat1) * pi / 180;
    final double dLng = (lng2 - lng1) * pi / 180;
    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) *
            cos(lat2 * pi / 180) *
            sin(dLng / 2) *
            sin(dLng / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return r * c;
  }

  // Drive a smooth transition from the current marker position to a
  // PREDICTED future position derived from the velocity between the last
  // two real socket packets. This is the trick Google Maps Navigation uses
  // to keep the chevron at "where the driver actually is right now" even
  // though GPS/socket updates only arrive every few seconds: project ahead,
  // then gently correct when the next real packet lands.
  //
  // If we just tweened from packet[N-1] to packet[N], the marker would
  // always be ~one packet interval behind reality. By tweening from
  // packet[N] to (packet[N] + velocity × interval) we stay roughly in
  // sync with the real position, accepting that we may overshoot a bit
  // when the driver slows down — the next packet snaps it back smoothly.
  // Maximum plausible single-update displacement in metres.
  // A driver doing 120 km/h for 5 seconds covers ~167 m.
  // We use 500 m as a generous upper bound; anything beyond that
  // is almost certainly a stale or erroneous server packet.
  static const double _maxJumpMeters = 500.0;

  void _animateDriverTo(double toLat, double toLng, double? toBearing) {
    if (_markerAnimController == null) return;

    // ── OUTLIER / TELEPORT GUARD ────────────────────────────────────
    // The server occasionally emits a packet with coordinates that are
    // kilometres away from the driver's actual position (stale GPS fix,
    // wrong ride session leaking through, etc.).  Accepting it would
    // teleport the marker across the map and trigger spurious reroutes.
    // Once we have at least one confirmed fix, reject any update that
    // moves the marker more than _maxJumpMeters in a single step.
    if (_hasFirstFix) {
      final jumpM = _metersBetween(_interpLat, _interpLng, toLat, toLng);
      if (jumpM > _maxJumpMeters) {
        debugPrint(
            '[marker] outlier dropped — jump ${jumpM.toStringAsFixed(0)} m '
            '(from $_interpLat,$_interpLng to $toLat,$toLng)');
        return;
      }
    }

    // ── STANDSTILL FREEZE ──────────────────────────────────────────
    // If the new packet is within _standstillRadiusM of the locked-in
    // frozen position, treat the driver as parked: ignore this packet
    // entirely. The marker stays exactly where it was until the driver
    // actually moves out of the freeze radius. This kills both the
    // GPS-noise shake (raw packets jitter by 2–5 m at standstill) and
    // the camera tier creep that would otherwise zoom further in just
    // because the driver paused at a light.
    if (_isStandstill) {
      // Use the larger EXIT threshold for hysteresis — must move >15 m
      // from the frozen position before we unfreeze. This prevents the
      // stop-start jitter when the driver is crawling and consecutive
      // Kalman-smoothed packets hover just above/below the enter radius.
      final distFromFrozen =
          _metersBetween(_frozenLat, _frozenLng, toLat, toLng);
      if (distFromFrozen < _standstillExitM) {
        return; // still parked — ignore
      }
      _isStandstill = false;
      _emaVelocityMps = 0;
    }

    // 3D anti-wobble gate. If the driver barely moved between the
    // previous reported packet and this one, freeze the bearing to
    // whatever the marker is showing right now. Compares raw reported
    // positions (not projected targets) so the prediction logic below
    // doesn't accidentally make us think the driver moved further than
    // they actually did.
    if (_is3DMode && _hasLastReported) {
      final movedM =
          _metersBetween(_lastReportedLat, _lastReportedLng, toLat, toLng);
      if (movedM < _headingFreezeDistanceM3D) {
        toBearing = _interpBearing;
      }
    }

    // Measure real socket cadence so the tween duration matches it.
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    int sinceLastMs = 0;
    if (_lastFixEpochMs != 0) {
      sinceLastMs = nowMs - _lastFixEpochMs;
      // Ignore absurd gaps (>15 s) — likely a resume after background.
      if (sinceLastMs > 500 && sinceLastMs < 15000) {
        // EMA smoothing so a single jittery packet doesn't swing duration.
        _avgFixIntervalMs = _avgFixIntervalMs * 0.6 + sinceLastMs * 0.4;
      }
    }

    // First fix — seed without animation so the marker appears instantly.
    if (!_hasFirstFix) {
      _hasFirstFix = true;
      _interpLat = toLat;
      _interpLng = toLng;
      _interpBearing = toBearing ?? 0;
      _animFromLat = toLat;
      _animFromLng = toLng;
      _animFromBearing = _interpBearing;
      _animToLat = toLat;
      _animToLng = toLng;
      _animToBearing = _interpBearing;
      livelat = toLat;
      livelong = toLng;
      if (toBearing != null) _driverHeading = toBearing;
      _lastReportedLat = toLat;
      _lastReportedLng = toLng;
      _hasLastReported = true;
      _lastFixEpochMs = nowMs;
      return;
    }

    // ── DEAD-RECKONING PREDICTION ─────────────────────────────────
    //
    // Compute the velocity between the previous REPORTED position and
    // this new reported position, then project that velocity forward
    // for one expected packet interval to predict where the driver will
    // be when the next packet arrives. The tween targets this predicted
    // point, NOT the raw new packet position — that's how Google Maps
    // keeps the chevron at "real time" instead of one interval behind.
    double targetLat = toLat;
    double targetLng = toLng;
    double velocityMps = 0;
    if (_hasLastReported && sinceLastMs > 500 && sinceLastMs < 15000) {
      final double movedM =
          _metersBetween(_lastReportedLat, _lastReportedLng, toLat, toLng);

      // Enter standstill when the driver hasn't moved more than
      // _standstillEnterM since the previous packet. Use a smaller enter
      // threshold than the exit threshold (hysteresis) so we only freeze
      // when the driver is clearly stopped, not when crawling slowly.
      if (movedM < _standstillEnterM) {
        _isStandstill = true;
        _frozenLat = toLat;
        _frozenLng = toLng;
        _lastReportedLat = toLat;
        _lastReportedLng = toLng;
        _lastFixEpochMs = nowMs;
        return;
      }

      // Velocity in m/s, derived from the actual time gap.
      velocityMps = movedM / (sinceLastMs / 1000.0);
      // How far to project ahead — half an expected packet interval.
      // Using the full interval (1.0×) placed the marker ~one full gap
      // ahead of the driver's actual GPS, which visually showed the
      // marker past upcoming turns before the driver had made them.
      // At 0.5× the marker leads by only ~half the gap, closely matching
      // what the driver's own app shows as their real-time position.
      final double projectMs = _avgFixIntervalMs * 0.5;
      double projectM = velocityMps * (projectMs / 1000.0);
      // Cap the projection so a single noisy packet (or a wrong velocity
      // estimate) can't fling the marker far ahead. Never project more
      // than 0.75× the inter-packet distance.
      final double maxProjectM = movedM * 0.75;
      if (projectM > maxProjectM) projectM = maxProjectM;
      // Skip projection entirely at very low speed — at <1 m/s we're
      // basically stopped and projecting would just amplify GPS noise.
      if (velocityMps >= 1.0 && projectM > 0.5) {
        // Bearing for projection: use the reported heading if available
        // (more accurate during turns), otherwise derive it from the
        // packet-to-packet delta.
        double projBearingDeg;
        if (toBearing != null) {
          projBearingDeg = toBearing;
        } else {
          projBearingDeg =
              _bearingBetween(_lastReportedLat, _lastReportedLng, toLat, toLng);
        }
        final projected =
            _projectLatLng(toLat, toLng, projectM, projBearingDeg);
        targetLat = projected.$1;
        targetLng = projected.$2;
      }
    }

    // Smooth the per-packet velocity into an EMA before using it for
    // tier selection. Without smoothing, packet jitter (e.g. one late
    // packet that's only ~3 m apart even though the driver was doing
    // highway speed) drops the derived velocity below the slow/highway
    // threshold and the camera never zooms out. The EMA tracks the
    // trend over the last ~3 packets so a single noisy packet doesn't
    // poison the tier.
    if (_emaVelocityMps == 0) {
      _emaVelocityMps = velocityMps; // bootstrap on first usable packet
    } else {
      _emaVelocityMps = _emaVelocityMps * 0.6 + velocityMps * 0.4;
    }

    // Update camera tier targets based on this packet's smoothed
    // velocity, turn rate, and distance to the next destination.
    // Mirrors the driver app's onSmartCameraUpdate. The animation
    // tick smooths the actual camera toward these targets every frame.
    _updateNavCameraTargets(
      driverLat: toLat,
      driverLng: toLng,
      velocityMps: _emaVelocityMps,
      newBearing: toBearing ?? _interpBearing,
    );
    _lastVelocityMps = velocityMps;

    // Start tween from current interpolated position (not the stale
    // previous tween target — that prevents rubber-banding when packets
    // arrive earlier or later than expected).
    _animFromLat = _interpLat;
    _animFromLng = _interpLng;
    _animFromBearing = _interpBearing;
    _animToLat = targetLat;
    _animToLng = targetLng;
    // Use shortest-angle target for bearing so wrap-around doesn't spin.
    final targetBearing = toBearing ?? _interpBearing;
    _animToBearing = _animFromBearing +
        _shortestBearingDelta(_animFromBearing, targetBearing);
    // Start the dedicated 700 ms bearing tween. Position tween is much
    // longer (~5 s) but bearing snaps fast so the marker (and camera)
    // visibly rotate to face a new direction within a second of the
    // turn instead of dragging for the full position tween duration.
    _bearingTweenStartedAtMs = nowMs;

    // Tween duration = 1.0× the EMA + 600 ms buffer.
    //
    // Why this short: we tween to a PREDICTED future position (not the
    // raw packet position), so the prediction is itself the late-packet
    // safety net. If a packet is genuinely late, the marker is still
    // gliding toward the predicted future and is roughly at the right
    // place when the late packet finally arrives — no freeze, just a
    // smooth correction.
    //
    // The previous sizing (1.3× EMA + 1500 ms) was a belt-and-suspenders
    // safety net AND the prediction, which double-counted the lag
    // protection and left the marker visibly ~40% of a packet interval
    // BEHIND reality. On a 4 s cadence + 60 km/h, that's ~28 m of
    // visible lag — the customer sees the marker trailing where the
    // driver actually is.
    //
    // New sizing: on a 4 s cadence, 4.6 s tween. Next packet at 4 s
    // arrives at progress 0.87 — the marker has covered 87% of the way
    // to the prediction target (which itself was roughly the next
    // packet's position). Net visible lag: a few percent of a packet
    // interval, ~3 m at 60 km/h. Bearing has its own dedicated 700 ms
    // tween so the longer position tween doesn't drag rotation.
    final int durMs =
        ((_avgFixIntervalMs * 1.0) + 600).clamp(1500, 8000).toInt();
    _markerAnimController!
      ..stop()
      ..duration = Duration(milliseconds: durMs)
      ..reset()
      ..forward();

    // Remember this packet's RAW reported position for the next velocity
    // calculation. Critical that this is the raw `toLat/toLng`, not the
    // projected `targetLat/Lng` — otherwise velocity compounds.
    _lastReportedLat = toLat;
    _lastReportedLng = toLng;
    _hasLastReported = true;
    _lastFixEpochMs = nowMs;
  }

  /// Bearing in degrees from (lat1,lng1) to (lat2,lng2). Same formula
  /// as the driver app's calculateDegrees but inlined locally to keep
  /// this file self-contained.
  double _bearingBetween(double lat1, double lng1, double lat2, double lng2) {
    final double phi1 = lat1 * pi / 180;
    final double phi2 = lat2 * pi / 180;
    final double dLng = (lng2 - lng1) * pi / 180;
    final double y = sin(dLng) * cos(phi2);
    final double x = cos(phi1) * sin(phi2) - sin(phi1) * cos(phi2) * cos(dLng);
    final double brng = atan2(y, x) * 180 / pi;
    return (brng + 360) % 360;
  }

  /// Project a LatLng forward by [distanceM] meters along [bearingDeg].
  /// Equirectangular approximation — accurate enough for sub-kilometer
  /// hops, which is all we need for one packet's worth of prediction.
  (double, double) _projectLatLng(
      double lat, double lng, double distanceM, double bearingDeg) {
    const double earthR = 6371000.0;
    final double br = bearingDeg * pi / 180;
    final double dOverR = distanceM / earthR;
    final double lat1 = lat * pi / 180;
    final double lng1 = lng * pi / 180;
    final double lat2 =
        asin(sin(lat1) * cos(dOverR) + cos(lat1) * sin(dOverR) * cos(br));
    final double lng2 = lng1 +
        atan2(sin(br) * sin(dOverR) * cos(lat1),
            cos(dOverR) - sin(lat1) * sin(lat2));
    return (lat2 * 180 / pi, lng2 * 180 / pi);
  }

  /// Pick the camera tier (zoom + tilt target) for the next frame based
  /// on driver speed, turn rate, and distance to the next destination.
  /// Mirrors the driver app's onSmartCameraUpdate behaviour, but with
  /// thresholds tuned for the customer side.
  ///
  /// Why the thresholds differ from the driver app:
  /// the driver app gets `Position.speed` directly from GPS — the
  /// receiver's instantaneous Doppler-derived value, very accurate.
  /// The customer app derives speed from the *distance between two
  /// consecutive socket packets divided by the time gap* — this is a
  /// per-packet AVERAGE, and it's noisy because (a) the server may
  /// snap-to-road or smooth positions and (b) packet arrival timing
  /// jitters by 1–2 s. So the same real speed produces a much wider
  /// distribution of derived velocities. We compensate with a lower
  /// highway threshold AND smooth the input via _emaVelocityMps before
  /// it gets here.
  ///
  /// Tiers:
  ///   • turning OR very slow (<1.5 m/s)      → zoom 19, tilt 65°
  ///   • slow city cruising  (<6 m/s)         → zoom 18, tilt 55°
  ///   • highway cruising    (≥6 m/s)         → zoom 17, tilt 45°
  ///   • within 200 m of next destination     → forced 19/65 (final approach)
  void _updateNavCameraTargets({
    required double driverLat,
    required double driverLng,
    required double velocityMps,
    required double newBearing,
  }) {
    // Heading delta = how sharply the driver just turned. We compute it
    // against the previously remembered tier-bearing (not the smoothed
    // animation bearing) so the tier reacts as soon as the new packet
    // arrives, not after the smoother catches up.
    final double headingDelta =
        _shortestBearingDelta(_lastTierBearing, newBearing).abs();
    _lastTierBearing = newBearing;

    // Velocity thresholds are deliberately conservative because customer-side
    // speed is derived from packet-to-packet distance/time — a single late or
    // Kalman-damped packet can make a 60 km/h driver look like 1 m/s.
    // We only use speed to pick between two tiers (city vs highway) and let
    // the slow zoom tau (3 s) absorb transient mis-classifications rather than
    // trying to gate aggressively here.
    //
    // "Turning" only from heading delta (not speed) so a straight highway
    // driver at slow derived velocity doesn't get the zoomed-in turn tier.
    final bool isTurning = headingDelta > 30;
    final bool isHighway = velocityMps >= 8; // ~29 km/h — conservative
    if (isTurning) {
      _navZoomTarget = 18.5;
      _navTiltTarget = 60;
    } else if (isHighway) {
      _navZoomTarget = 16.5;
      _navTiltTarget = 45;
    } else {
      _navZoomTarget = 17.5;
      _navTiltTarget = 50;
    }

    // Final-approach override — if the driver is within 200 m of the
    // active destination (drop while in-progress, pickup otherwise),
    // zoom in and tilt up regardless of speed/turn so the user sees
    // the arrival pin clearly.
    LatLng? activeDest;
    if (_socketStatus == "3" && latitudedrop != 0 && longitudedrop != 0) {
      activeDest = LatLng(latitudedrop, longitudedrop);
    } else if (_socketStatus != "2") {
      activeDest = LatLng(widget.lat, widget.long);
    }
    if (activeDest != null) {
      final double distToDest = _metersBetween(
          driverLat, driverLng, activeDest.latitude, activeDest.longitude);
      if (distToDest < 200) {
        _navZoomTarget = 19.0;
        _navTiltTarget = 65;
      }
    }
  }

  void _onMarkerAnimTick() {
    // LINEAR interpolation for position — this is what Google Nav SDK and
    // Mapbox use. Easing curves (ease-out, etc.) cause visible rubber-banding
    // at steady socket cadence because the underlying physical motion is
    // already linear between fixes. Keep the tween raw.
    final double t = _markerAnimController?.value ?? 1.0;
    _interpLat = _animFromLat + (_animToLat - _animFromLat) * t;
    _interpLng = _animFromLng + (_animToLng - _animFromLng) * t;
    // Bearing has its OWN tween progress, computed against wall-clock,
    // NOT against the position tween's `t`. Bearing reaches the new
    // target in ~700 ms regardless of how long the position tween takes.
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final int bearingElapsedMs = nowMs - _bearingTweenStartedAtMs;
    final double bt = (_bearingTweenStartedAtMs == 0)
        ? 1.0
        : (bearingElapsedMs / _kBearingTweenMs).clamp(0.0, 1.0);
    _interpBearing =
        _animFromBearing + (_animToBearing - _animFromBearing) * bt;

    // Mirror the interpolated state into the globals that other code reads.
    livelat = _interpLat;
    livelong = _interpLng;
    _driverHeading = _interpBearing;

    // 1) Project the interpolated position onto the route polyline so we
    //    can snap the marker visually onto the road in the next step.
    //    This also trims the polyline as a side effect.
    _trimRouteToDriver(_interpLat, _interpLng);

    // 2) Snap-to-route with hysteresis: switch INTO snapped mode at 20 m,
    //    switch OUT at 30 m. A single threshold caused the marker to bounce
    //    between the road projection and the raw GPS position when the
    //    driver hovered near the boundary — two points potentially 5–15 m
    //    apart, which looks like jitter even with a perfect Kalman filter.
    if (_snappedProj != null) {
      if (!_isOnRoute && _snappedDistMeters <= _snapEnterMeters) {
        _isOnRoute = true;
      } else if (_isOnRoute && _snappedDistMeters > _snapExitMeters) {
        _isOnRoute = false;
      }
    } else {
      _isOnRoute = false;
    }
    final LatLng renderPos =
        _isOnRoute ? _snappedProj! : LatLng(_interpLat, _interpLng);

    // Smooth the marker's rotation toward the same route-ahead bearing
    // the camera uses (falling back to the packet-derived bearing when
    // off-route), so the car icon rotates through curves instead of
    // stepping between polyline segments. Uses its own time constant
    // (_markerBearingTau) slightly tighter than the camera so the car
    // visually leads the map rotation by a hair — feels natural and
    // matches the driver app.
    final double markerBearingTarget = (_isOnRoute && _routeAheadBearing != null)
        ? _routeAheadBearing!
        : _interpBearing;
    final int markerNowMicros = DateTime.now().microsecondsSinceEpoch;
    double markerDt = 0;
    if (_lastMarkerFrameMicros != null) {
      markerDt = (markerNowMicros - _lastMarkerFrameMicros!) /
          Duration.microsecondsPerSecond.toDouble();
      if (markerDt > 0.1) markerDt = 0.1;
    }
    _lastMarkerFrameMicros = markerNowMicros;
    if (markerDt > 0) {
      final double markerAlpha = 1 - exp(-markerDt / _markerBearingTau);
      double mDiff = (markerBearingTarget - _markerRenderBearing) % 360.0;
      if (mDiff > 180) mDiff -= 360;
      if (mDiff < -180) mDiff += 360;
      _markerRenderBearing =
          (_markerRenderBearing + mDiff * markerAlpha) % 360.0;
      if (_markerRenderBearing < 0) _markerRenderBearing += 360.0;
    } else {
      _markerRenderBearing = markerBearingTarget;
    }

    // 3) Slide the marker.
    _updateMarkerFast(renderPos, _markerRenderBearing);

    // Keep the camera glued to the marker. Mirrors the driver app's
    // onMarkerFrame loop: 2D is plain top-down follow at constant zoom,
    // 3D is the full nav-view experience with adaptive zoom/tilt
    // (smoothed every tick) and a lookahead target so the marker sits
    // at the lower-third of the screen instead of dead-center.
    if (_userPanned || _mapController == null || !_hasFramedPickupDrop) {
      return;
    }

    // Compute dt since the previous camera apply (seconds), clamped so
    // a long pause (app backgrounded, slow socket) can't teleport the
    // smoother.
    final int nowMicros = DateTime.now().microsecondsSinceEpoch;
    double dt;
    if (_lastCamFrameMicros == null) {
      dt = 0;
    } else {
      dt = (nowMicros - _lastCamFrameMicros!) /
          Duration.microsecondsPerSecond.toDouble();
      if (dt > 0.1) dt = 0.1;
    }
    _lastCamFrameMicros = nowMicros;

    // Prefer the bearing of the road AHEAD (averaged along the polyline
    // ~60 m forward of the snapped driver position) over the raw packet-
    // delta bearing when the driver is comfortably on the route. This is
    // what makes the 3D camera rotate smoothly through curves so the
    // route always points "up" — mirroring the driver app and Google
    // Maps nav view. When the driver is off-route or we don't have a
    // route bearing, fall back to the packet-derived `_interpBearing`.
    final double bearingTarget =
        (_routeAheadBearing != null && _isOnRoute)
            ? _routeAheadBearing!
            : _interpBearing;

    // Exponential smoothing of zoom/tilt/bearing toward the targets set
    // by _updateNavCameraTargets on each socket packet.
    if (dt > 0) {
      final double zoomAlpha = 1 - exp(-dt / _camZoomTau);
      final double tiltAlpha = 1 - exp(-dt / _camTiltTau);
      final double bearingAlpha = 1 - exp(-dt / _camBearingTau);
      _navZoom = _navZoom + (_navZoomTarget - _navZoom) * zoomAlpha;
      _navTilt = _navTilt + (_navTiltTarget - _navTilt) * tiltAlpha;
      // Shortest-path angular blend for bearing.
      double hDiff = (bearingTarget - _navHeading) % 360.0;
      if (hDiff > 180) hDiff -= 360;
      if (hDiff < -180) hDiff += 360;
      _navHeading = (_navHeading + hDiff * bearingAlpha) % 360.0;
      if (_navHeading < 0) _navHeading += 360.0;
    } else {
      _navHeading = bearingTarget;
    }

    // Throttle moveCamera calls to ~30 fps. The smoother above still
    // runs every tick (~60 Hz) so the params are always fresh — we
    // just don't hit the platform channel on every single frame.
    _camApplyCount++;
    if (_camApplyCount % 2 != 0) return;

    // Wrap moveCamera in try/catch. The animation tick fires from a
    // Ticker that lives on the vsync — if the GoogleMap subtree has been
    // torn down between the guard above and this frame, _mapController
    // points at a disposed platform view and moveCamera throws StateError.
    // On catch, drop our reference so the next frame bails at the null
    // check above instead of throwing again.
    try {
      if (_is3DMode) {
        // 3D nav: position the camera target slightly AHEAD of the
        // driver along the direction of travel, so the road scrolls
        // naturally toward the horizon instead of the driver sitting
        // dead-center. Lookahead distance scales with tilt — at higher
        // tilt the camera looks further forward so we project less.
        final double hr = _navHeading * (pi / 180.0);
        final double ahead =
            _navTilt >= 60 ? 120.0 : (_navTilt >= 50 ? 200.0 : 350.0);
        const double latPm = 1.0 / 111320.0;
        final double lngPm = 1.0 / (111320.0 * cos(_interpLat * pi / 180.0));
        final LatLng target = LatLng(
          _interpLat + ahead * latPm * cos(hr),
          _interpLng + ahead * lngPm * sin(hr),
        );
        _mapController!
            .moveCamera(CameraUpdate.newCameraPosition(CameraPosition(
          target: target,
          zoom: _navZoom,
          bearing: _navHeading,
          tilt: _navTilt,
        )));
      } else {
        // 2D top-down — center on the marker, no bearing, no tilt.
        _mapController!
            .moveCamera(CameraUpdate.newCameraPosition(CameraPosition(
          target: LatLng(_interpLat, _interpLng),
          zoom: _followZoomLevel2D,
          bearing: 0,
          tilt: 0,
        )));
      }
    } catch (e) {
      // GoogleMap torn down underneath us — drop the stale pointer so
      // we don't keep throwing every frame until dispose lands.
      _mapController = null;
    }
  }

  // Per-frame marker update — runs ~60 Hz off the animation tick.
  //
  // We cache the BitmapDescriptor per (mode, bytes) pair so PNG
  // decoding doesn't run on every frame. But the Marker itself is
  // constructed fresh every frame instead of using copyWith — the
  // copyWith path was observed to leave the marker visually stuck on
  // some devices because google_maps_flutter's native diff layer
  // didn't reliably pick up the position change. A fresh Marker
  // forces a clean diff and two object allocations per frame is
  // negligible.
  void _updateMarkerFast(LatLng position, double bearing) {
    final iconBytes = _activeDriverIconBytes;
    if (iconBytes == null) return;

    // Resolve (and lazily build) the BitmapDescriptor for the active mode.
    final bytesHash = identityHashCode(iconBytes);
    BitmapDescriptor? bitmap;
    if (_is3DMode) {
      if (_cachedDriverBitmap3D == null ||
          _cachedDriverBitmap3DHash != bytesHash) {
        _cachedDriverBitmap3D = BitmapDescriptor.fromBytes(iconBytes);
        _cachedDriverBitmap3DHash = bytesHash;
      }
      bitmap = _cachedDriverBitmap3D;
    } else {
      if (_cachedDriverBitmap2D == null ||
          _cachedDriverBitmap2DHash != bytesHash) {
        _cachedDriverBitmap2D = BitmapDescriptor.fromBytes(iconBytes);
        _cachedDriverBitmap2DHash = bytesHash;
      }
      bitmap = _cachedDriverBitmap2D;
    }
    if (bitmap == null) return;

    const markerId = MarkerId("destination");
    // Always flat:true — the car icon lies on the ground plane and
    // tilts with the map, which is how Google Maps nav view renders
    // the car. Upright billboards (flat:false) stand up like pins and
    // look "regular" instead of looking like a car on the road.
    markers[markerId] = Marker(
      markerId: markerId,
      icon: bitmap,
      position: position,
      rotation: bearing,
      anchor: const Offset(0.5, 0.5),
      flat: true,
    );
    if (mounted) setState(() {});
  }

  updatemarker(LatLng position, String id, String imageUrl,
      {double? heading}) async {
    // Only fetch the vehicle icon when we get a new, valid URL. Skip fetches
    // for empty/invalid URLs (which resolve to file:/// and fail) so location
    // updates never clobber the icon that was loaded at ride start.
    final bool isValidUrl = imageUrl.isNotEmpty && imageUrl.startsWith('http');
    if (isValidUrl &&
        (_cachedDriverIconUrl != imageUrl ||
            _cachedDriverIconBytes == null ||
            _cachedDriverIconBytes3D == null)) {
      _cachedDriverIconBytes = await getNetworkImage(imageUrl,
          targetWidth: _driverIconSize2D, targetHeight: _driverIconSize2D);
      _cachedDriverIconBytes3D = await getNetworkImage(imageUrl,
          targetWidth: _driverIconSize3D, targetHeight: _driverIconSize3D);
      _cachedDriverIconUrl = imageUrl;
    }
    final iconBytes = _activeDriverIconBytes;
    // If we still have no cached icon (e.g. first frame before image loads),
    // fall back to a default marker instead of crashing or rendering blank.
    if (iconBytes == null) {
      final markerId = MarkerId(id);
      markers[markerId] = Marker(
        markerId: markerId,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        position: position,
        rotation: heading ?? 0,
        anchor: const Offset(0.5, 0.5),
        // Always flat. The previous `flat: heading != null` produced an
        // upright billboard whenever the first packet had no heading,
        // which made the marker look "tilted" in 3D view because it
        // stood up like a pin instead of lying on the road plane.
        // We have no heading yet, so rotation defaults to 0 (north-up)
        // — that's fine; flat: true is what makes the icon belong to
        // the ground plane.
        flat: true,
      );
      if (mounted) setState(() {});
      return;
    }
    final markerId = MarkerId(id);
    markers[markerId] = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(iconBytes),
      position: position,
      rotation: heading ?? 0,
      anchor: const Offset(0.5, 0.5),
      // Always flat — see comment above. The car icon should lie on
      // the road and tilt with the map, matching what _updateMarkerFast
      // does on every animation tick.
      flat: true,
    );
    if (mounted) setState(() {});
  }

  void _enterNavView() {
    if (!mounted || _mapController == null) return;
    setState(() {
      _is3DMode = true;
      _userPanned = false;
    });
    // Apply custom map style in 3D mode
    if (themeForMap.isNotEmpty) {
      try {
        _mapController!.setMapStyle(themeForMap);
      } catch (_) {}
    }
    // Swap the marker icon to the larger 3D variant so it reads clearly
    // against the tilted ground. Falls back silently if the bigger icon
    // hasn't been cached yet — the next updatemarker() call will populate it.
    _updateMarkerFast(LatLng(livelat, livelong), _driverHeading ?? 0);
    _mapController!.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(
      target: LatLng(livelat, livelong),
      zoom: _followZoomLevel3D,
      bearing: _driverHeading ?? 0,
      tilt: 60,
    )));
  }

  void _exitNavView() {
    if (!mounted || _mapController == null) return;
    setState(() {
      _is3DMode = false;
      _userPanned = false;
    });
    // Clear custom style in 2D mode — restore default Google Maps look
    try {
      _mapController!.setMapStyle(null);
    } catch (_) {}
    // Swap back to the normal-size marker icon.
    _updateMarkerFast(LatLng(livelat, livelong), _driverHeading ?? 0);
    _mapController!.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(
      target: LatLng(livelat, livelong),
      zoom: _followZoomLevel2D,
      bearing: 0,
      tilt: 0,
    )));
  }

  void _recenterCamera() {
    if (!mounted || _mapController == null) return;
    setState(() {
      _userPanned = false;
    });
    if (_is3DMode) {
      _mapController!
          .animateCamera(CameraUpdate.newCameraPosition(CameraPosition(
        target: LatLng(livelat, livelong),
        zoom: _followZoomLevel3D,
        bearing: _driverHeading ?? 0,
        tilt: 60,
      )));
    } else {
      // User explicitly tapped recenter — reset the framing flag so the
      // fit runs even if we already framed once this phase.
      _hasFramedPickupDrop = false;
      _fitBoundsToShowPickupAndDrop();
    }
  }

  void _followDriverCamera() {
    if (!mounted || _mapController == null) return;
    if (_userPanned) return;
    if (!_is3DMode) return;
    final double hr = (_driverHeading ?? 0) * (3.141592653589793 / 180.0);
    const double ahead = 250.0;
    const double latPm = 1.0 / 111320.0;
    final double lngPm = 1.0 / (111320.0 * 0.9848); // cos(10°) approx
    final LatLng target = LatLng(
      livelat + ahead * latPm * cos(hr),
      livelong + ahead * lngPm * sin(hr),
    );
    _mapController!.moveCamera(CameraUpdate.newCameraPosition(CameraPosition(
      target: target,
      zoom: 18.0,
      bearing: _driverHeading ?? 0,
      tilt: 60,
    )));
  }

  /// Open the chat screen as a draggable bottom sheet so the customer
  /// can reply without leaving the ride map. Mirrors the driver app's
  /// _openChatBottomSheet — same style, same throttling.
  ///
  /// Throttled by [_chatSheetOpen] so consecutive incoming messages
  /// don't open multiple stacked sheets.
  void _openChatBottomSheet() {
    if (!mounted) return;
    if (_chatSheetOpen) return;
    _chatSheetOpen = true;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollController) {
            return ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              child: const ChatScreen(),
            );
          },
        );
      },
    ).whenComplete(() {
      _chatSheetOpen = false;
    });
  }

  // Google Maps "navigation view" polyline palette. Matches the driver app
  // exactly so both sides of the ride look visually consistent:
  //   • navBlueOutline — darker, wider, lower z-index
  //   • navBlue        — the nav-blue line, narrower, on top
  // Both polylines are written together by _writeRoutePolyline so they
  // stay in perfect sync while the per-frame trim retracts them behind
  // the driver marker.
  static const Color _navBlue = Color(0xFF4285F4);
  static const Color _navBlueOutline = Color(0xFF1A56C4);
  static const int _navPolylineWidth = 10;
  static const int _navPolylineOutlineWidth = 12;
  static const PolylineId _navPolyId = PolylineId('poly');
  static const PolylineId _navPolyOutlineId = PolylineId('poly_outline');

  addPolyLine(List<LatLng> polylineCoordinates, {Color color = _navBlue}) {
    // Reroute request has resolved — allow the next off-route trigger.
    _rerouteInFlight = false;
    if (polylineCoordinates.isEmpty) return;
    // Cache the full route so the interpolator can trim it smoothly.
    _fullRoutePoints = List<LatLng>.from(polylineCoordinates);
    _routePolylineColor = color;
    _routeNearestIndex = 0;
    _offRouteStrikes = 0;
    _writeRoutePolyline(polylineCoordinates);
    if (mounted) setState(() {});
  }

  /// Writes (or updates) the nav-blue polyline + its darker outline.
  /// Used by both the initial Directions-API drop and the per-frame trim.
  ///
  /// Always constructs fresh Polyline objects instead of copyWith because
  /// google_maps_flutter's native diff layer has been observed to fail to
  /// pick up point-only changes via copyWith in some conditions, which
  /// visually looks like "stale polyline segments stacking up as the
  /// marker moves forward". Two fresh object allocations per frame is
  /// negligible vs. the correctness win.
  void _writeRoutePolyline(List<LatLng> points) {
    if (points.length < 2) return;

    polylines[_navPolyOutlineId] = Polyline(
      polylineId: _navPolyOutlineId,
      color: _navBlueOutline,
      points: points,
      width: _navPolylineOutlineWidth,
      startCap: Cap.roundCap,
      endCap: Cap.roundCap,
      jointType: JointType.round,
      zIndex: 0,
    );

    polylines[_navPolyId] = Polyline(
      polylineId: _navPolyId,
      color: _routePolylineColor,
      points: points,
      width: _navPolylineWidth,
      startCap: Cap.roundCap,
      endCap: Cap.roundCap,
      jointType: JointType.round,
      zIndex: 1,
    );
  }

  // Project point p onto segment a-b and return the projected LatLng plus
  // the squared planar distance (good enough for <100m scales) from p to the
  // projection. Purely local — no API calls.
  (LatLng, double) _projectOnSegment(LatLng p, LatLng a, LatLng b) {
    final double ax = a.longitude, ay = a.latitude;
    final double bx = b.longitude, by = b.latitude;
    final double px = p.longitude, py = p.latitude;
    final double dx = bx - ax, dy = by - ay;
    final double lenSq = dx * dx + dy * dy;
    if (lenSq == 0) {
      final double ddx = px - ax, ddy = py - ay;
      return (a, ddx * ddx + ddy * ddy);
    }
    double t = ((px - ax) * dx + (py - ay) * dy) / lenSq;
    if (t < 0) t = 0;
    if (t > 1) t = 1;
    final double projX = ax + t * dx;
    final double projY = ay + t * dy;
    final double ddx = px - projX, ddy = py - projY;
    return (LatLng(projY, projX), ddx * ddx + ddy * ddy);
  }

  // Approx perpendicular distance in meters from (lat,lng) to the cached
  // polyline. Uses the same planar projection as _trimRouteToDriver but
  // converts the result to meters. Returns double.infinity if no route.
  double _perpDistanceToRouteMeters(double lat, double lng) {
    if (_fullRoutePoints.length < 2) return double.infinity;
    final driver = LatLng(lat, lng);
    double bestDistSq = double.infinity;
    final int start = _routeNearestIndex;
    final int end = (start + 80).clamp(0, _fullRoutePoints.length - 2).toInt();
    for (int i = start; i <= end; i++) {
      final (_, distSq) = _projectOnSegment(
          driver, _fullRoutePoints[i], _fullRoutePoints[i + 1]);
      if (distSq < bestDistSq) bestDistSq = distSq;
    }
    // distSq is in (degrees)^2. 1 deg lat ~= 111320 m; scale lng by cos(lat).
    final double degDist = sqrt(bestDistSq);
    const double mPerDegLat = 111320.0;
    final double mPerDegLng = 111320.0 * cos(lat * pi / 180).abs();
    // Rough scalar: use the smaller axis so we don't underestimate.
    final double mPerDeg = (mPerDegLat + mPerDegLng) / 2;
    return degDist * mPerDeg;
  }

  // Trim the visible polyline so it starts at the driver's projected position
  // on the route and runs to the destination. Called every animation tick —
  // no network, no setState cost beyond rebuilding one Polyline entry.
  //
  // ALSO populates _snappedProj / _snappedDistMeters which the marker
  // render path consumes to lock the marker visually onto the route. This
  // is a free byproduct of the projection scan we'd be doing anyway.
  void _trimRouteToDriver(double lat, double lng) {
    if (_fullRoutePoints.length < 2) {
      _snappedProj = null;
      _snappedDistMeters = double.infinity;
      return;
    }
    final driver = LatLng(lat, lng);

    // Scan a sliding window: 5 segments back + 80 forward from last known
    // nearest index. The backward look-back lets turns (where the driver
    // briefly moves closer to a previous segment) resolve correctly without
    // the trim jumping to the wrong part of the route.
    final int start =
        (_routeNearestIndex - 5).clamp(0, _fullRoutePoints.length - 2).toInt();
    final int end =
        (_routeNearestIndex + 80).clamp(0, _fullRoutePoints.length - 2).toInt();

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

    // Cache the projection so the marker render path can snap to the
    // route. distSq is in (degrees)^2 — convert to meters using the
    // same scalar approach as _perpDistanceToRouteMeters.
    _snappedProj = bestProj;
    final double degDist = sqrt(bestDistSq);
    const double mPerDegLat = 111320.0;
    final double mPerDegLng = 111320.0 * cos(lat * pi / 180).abs();
    final double mPerDeg = (mPerDegLat + mPerDegLng) / 2;
    _snappedDistMeters = degDist * mPerDeg;

    // Compute the direction of the road AHEAD of the driver by walking
    // forward along the polyline for ~60 m and averaging segment bearings
    // weighted by segment length. This gives a stable "where the road is
    // going" heading that matches what Google Maps / the driver app show
    // in 3D nav view — the map rotates with the curve of the road rather
    // than jittering with raw GPS packet-delta bearings.
    _routeAheadBearing = _computeRouteAheadBearing(bestIdx, bestProj);

    // Build the trimmed view: projected driver point + remaining route tail.
    final List<LatLng> trimmed = <LatLng>[
      bestProj,
      ..._fullRoutePoints.sublist(bestIdx + 1),
    ];

    // Delegate to the shared writer so the darker outline polyline stays
    // in sync with the main nav-blue polyline on every frame. Uses
    // copyWith under the hood so google_maps_flutter does an incremental
    // native update instead of a full teardown/rebuild — this is what
    // keeps the retracting line flicker-free.
    _writeRoutePolyline(trimmed);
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
      maneuver = step['maneuver'] as String;
      instruction = step['instructions'] as String? ?? maneuver;
      distM =
          _haversineKm(lat, lng, step['lat'] as double, step['lng'] as double) *
              1000.0;
      break;
    }
    setState(() {
      _navManeuver = maneuver;
      _navInstruction = instruction;
      _navDistanceM = distM;
    });
  }

  void _showNavStepsSheet() {
    final steps = _navSteps.where((s) {
      final m = (s['maneuver'] as String).toLowerCase();
      if (m == 'depart' ||
          m == 'arrive' ||
          m == 'straight' ||
          m == 'name_change') return false;
      return (s['polylineIndex'] as int) >= _routeNearestIndex;
    }).toList();
    if (steps.isEmpty) return;

    final isDark = notifier.isDark;
    final bg = isDark ? const Color(0xFF1A1A2E) : Colors.white;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        builder: (_, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_ios_new_rounded,
                          color: isDark ? Colors.white : Colors.black87,
                          size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Text('Turn-by-Turn',
                        style: TextStyle(
                          fontFamily: 'GoogleSans',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : Colors.black87,
                        )),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: steps.length,
                  separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: isDark ? Colors.white12 : Colors.black12),
                  itemBuilder: (_, i) {
                    final step = steps[i];
                    final maneuver = step['maneuver'] as String;
                    final instruction =
                        step['instructions'] as String? ?? maneuver;
                    final distM = _haversineKm(
                          _interpLat,
                          _interpLng,
                          step['lat'] as double,
                          step['lng'] as double,
                        ) *
                        1000.0;
                    final iconBg = _dNavBannerBgColor(maneuver);
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 6, horizontal: 0),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                            color: iconBg,
                            borderRadius: BorderRadius.circular(8)),
                        child: Icon(_dNavBannerIcon(maneuver),
                            color: Colors.white, size: 22),
                      ),
                      title: Text(instruction,
                          style: TextStyle(
                            fontFamily: 'GoogleSans',
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      trailing: distM > 0
                          ? Text(_dNavFmtDist(distM),
                              style: TextStyle(
                                fontFamily: 'GoogleSans',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white54 : Colors.black45,
                              ))
                          : null,
                      onTap: () {
                        Navigator.pop(context);
                        _mapController?.animateCamera(
                            CameraUpdate.newLatLngZoom(
                                LatLng(step['lat'] as double,
                                    step['lng'] as double),
                                17));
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

  /// Computes the bearing of the road ahead by walking forward along the
  /// polyline from [fromIdx] (starting at [fromPoint] — the snapped
  /// projection) and averaging segment bearings weighted by segment
  /// length, up to [_routeLookaheadMeters].
  ///
  /// Averaging is done in unit-vector space to handle the 0/360 wrap
  /// correctly (naive degree averaging of 359 and 1 yields 180, the exact
  /// opposite direction).
  ///
  /// Returns `null` when there isn't enough remaining route to compute a
  /// reliable bearing (e.g. within 10 m of the destination).
  double? _computeRouteAheadBearing(int fromIdx, LatLng fromPoint) {
    if (_fullRoutePoints.length < 2) return null;
    if (fromIdx >= _fullRoutePoints.length - 1) return null;

    double sumX = 0;
    double sumY = 0;
    double accumulatedMeters = 0;

    // First partial segment: from the snapped point to the next polyline
    // vertex. This avoids biasing the average toward whichever vertex the
    // driver happens to be closest to.
    LatLng a = fromPoint;
    int i = fromIdx;
    while (i < _fullRoutePoints.length - 1 &&
        accumulatedMeters < _routeLookaheadMeters) {
      final LatLng b = _fullRoutePoints[i + 1];
      final double segMeters =
          _metersBetween(a.latitude, a.longitude, b.latitude, b.longitude);
      if (segMeters > 0.5) {
        final double segBearingDeg =
            _bearingBetween(a.latitude, a.longitude, b.latitude, b.longitude);
        final double r = segBearingDeg * pi / 180.0;
        // Weight by segment length so longer segments dominate over
        // GPS-noise-sized micro-segments in the decoded polyline.
        sumX += sin(r) * segMeters;
        sumY += cos(r) * segMeters;
        accumulatedMeters += segMeters;
      }
      // Continue from the vertex we just reached.
      a = b;
      i++;
    }

    if (accumulatedMeters < 10.0) return null;
    double avgDeg = atan2(sumX, sumY) * 180.0 / pi;
    if (avgDeg < 0) avgDeg += 360.0;
    return avgDeg;
  }

  Future getDirections(
      {required PointLatLng lat1,
      required PointLatLng lat2,
      Color color = const Color(0xFF4285F4)}) async {
    List<LatLng> polylineCoordinates = [];
    List<Map<String, dynamic>> parsedNavSteps = [];

    // ── Routes API (primary) — polyline + maneuver steps ─────────────────
    bool routesApiSuccess = false;
    try {
      final routesBody = jsonEncode({
        'origin': {
          'location': {
            'latLng': {'latitude': lat1.latitude, 'longitude': lat1.longitude}
          }
        },
        'destination': {
          'location': {
            'latLng': {'latitude': lat2.latitude, 'longitude': lat2.longitude}
          }
        },
        'travelMode': 'DRIVE',
        'polylineQuality': 'HIGH_QUALITY',
        'polylineEncoding': 'ENCODED_POLYLINE',
        'languageCode': 'en-US',
      });
      final routesResp = await http
          .post(
            Uri.parse(
                'https://routes.googleapis.com/directions/v2:computeRoutes'),
            headers: {
              'Content-Type': 'application/json',
              'X-Goog-Api-Key': Config.mapkey,
              'X-Goog-FieldMask':
                  'routes.polyline.encodedPolyline,routes.legs.steps.navigationInstruction,routes.legs.steps.startLocation,routes.legs.steps.distanceMeters',
            },
            body: routesBody,
          )
          .timeout(const Duration(seconds: 15));

      if (routesResp.statusCode == 200) {
        final rData = jsonDecode(routesResp.body) as Map<String, dynamic>;
        final rRoutes = rData['routes'] as List?;
        if (rRoutes != null && rRoutes.isNotEmpty) {
          final rRoute = rRoutes[0] as Map<String, dynamic>;
          final enc = rRoute['polyline']?['encodedPolyline'] as String? ?? '';
          if (enc.isNotEmpty) {
            final decoded = polylinePoints.decodePolyline(enc);
            polylineCoordinates =
                decoded.map((p) => LatLng(p.latitude, p.longitude)).toList();

            // Parse maneuver steps
            final legs = rRoute['legs'] as List? ?? [];
            for (final leg in legs) {
              final steps =
                  (leg as Map<String, dynamic>)['steps'] as List? ?? [];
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
                for (int ci = 0; ci < polylineCoordinates.length; ci++) {
                  final d = _haversineKm(
                          sLat,
                          sLng,
                          polylineCoordinates[ci].latitude,
                          polylineCoordinates[ci].longitude) *
                      1000;
                  if (d < nearestDist) {
                    nearestDist = d;
                    nearestIdx = ci;
                  }
                }
                parsedNavSteps.add({
                  'lat': sLat,
                  'lng': sLng,
                  'maneuver': maneuver,
                  'instructions': nav['instructions'] as String? ?? maneuver,
                  'distanceMeters':
                      (s['distanceMeters'] as num?)?.toDouble() ?? 0.0,
                  'polylineIndex': nearestIdx,
                });
              }
            }
            routesApiSuccess = polylineCoordinates.isNotEmpty;
          }
        }
      }
    } catch (e) {
      debugPrint('[route] Routes API failed: $e');
    }

    // ── Directions API fallback ───────────────────────────────────────────
    if (!routesApiSuccess) {
      polylineCoordinates = [];
      try {
        final result = await polylinePoints.getRouteBetweenCoordinates(
          request: PolylineRequest(
              origin: lat1, destination: lat2, mode: TravelMode.driving),
          googleApiKey: Config.mapkey,
        );
        if (result.points.isNotEmpty) {
          for (var point in result.points) {
            polylineCoordinates.add(LatLng(point.latitude, point.longitude));
          }
        }
      } catch (e) {
        debugPrint('[route] getDirections fallback failed: $e');
      }
    }

    if (parsedNavSteps.isNotEmpty && mounted) {
      setState(() => _navSteps = parsedNavSteps);
      if (_interpLat != 0) _updateNavHud(_interpLat, _interpLng);
    }
    // addPolyLine always clears _rerouteInFlight (even with empty coords),
    // so a failed Directions call won't leave the reroute guard stuck.
    addPolyLine(polylineCoordinates, color: color);
  }

  /// Straight-line distance in km between two lat/lng points (Haversine).
  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) *
            cos(lat2 * pi / 180) *
            sin(dLon / 2) *
            sin(dLon / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  // Last ETA value actually shown — only steps down when change ≥ 5 min
  int _displayedEtaMin = 0;

  /// Returns a stable ETA label that only updates when the computed value
  /// is 5+ minutes less than what's shown. Small GPS jitter is absorbed.
  String _etaLabel(int min) {
    if (_displayedEtaMin == 0) {
      // First call — seed immediately
      _displayedEtaMin = min.clamp(1, 999);
    } else if ((_displayedEtaMin - min) >= 5) {
      // Driver is genuinely closer — step the display down
      _displayedEtaMin = min.clamp(1, 999);
    }
    // Change < 5 min is ignored — chip stays stable
    return "$_displayedEtaMin min away";
  }

  DateTime? _lastRouteDrawTime;
  double _lastRouteLat = 0;
  double _lastRouteLng = 0;

  /// Draw two concentric proximity rings around [center]. Pass `null` to
  /// hide the rings entirely. The same circle IDs are reused regardless of
  /// which destination (pickup or drop) the rings are anchored to, so a
  /// transition from "near pickup" to "near drop" cleanly replaces the
  /// rings instead of stacking them.
  void _updateProximityCircles({LatLng? center}) {
    if (!mounted) return;
    if (center != null) {
      _proximityCircles = {
        Circle(
          circleId: const CircleId('near-outer'),
          center: center,
          radius: _outerProximityMeters.toDouble(),
          strokeColor: const Color(0x33EDCE0F),
          fillColor: const Color(0x1AEDCE0F),
          strokeWidth: 2,
        ),
        Circle(
          circleId: const CircleId('near-inner'),
          center: center,
          radius: _innerProximityMeters.toDouble(),
          strokeColor: const Color(0x66EDCE0F),
          fillColor: const Color(0x22EDCE0F),
          strokeWidth: 2,
        ),
      };
    } else {
      _proximityCircles = {};
    }
    setState(() {});
  }

  void _drawRoute({bool force = false}) {
    // Determine which phase we SHOULD be drawing right now.
    final String desiredPhase = timervarable ? 'drop' : 'pickup';

    // Phase transition (e.g. ride just started: pickup→drop) — invalidate
    // the cached polyline so the off-route guard below doesn't keep trimming
    // the stale pickup route after the driver is heading to the drop. Also
    // reset the bounds-framing flag so the new phase gets one wide framing
    // shot (driver + drop) before settling into constant-zoom follow.
    if (_fullRoutePoints.isNotEmpty && _routePhase != desiredPhase) {
      _fullRoutePoints = [];
      _routeNearestIndex = 0;
      _offRouteStrikes = 0;
      _hasFramedPickupDrop = false;
      // Drop BOTH the nav-blue line and its darker outline so the next
      // phase (driver→drop) starts with a clean slate.
      polylines.remove(_navPolyId);
      polylines.remove(_navPolyOutlineId);
    }

    // Skip refetches while the driver is still on the cached polyline — the
    // interpolator is trimming it smoothly every frame. Only re-fetch from
    // the Directions API when the driver is genuinely not following the
    // current path:
    //   - no route is cached yet, OR
    //   - caller explicitly forced (e.g. phase change to/from ride-started), OR
    //   - the driver has been > _offRouteThresholdMeters from the cached
    //     polyline for _offRouteStrikesRequired consecutive fixes (the
    //     single-strike case is almost always GPS jitter in a tunnel or
    //     urban canyon — requiring 2 consecutive strikes kills false
    //     positives while still catching a real wrong-turn within ~6–10 s).
    if (!force && _fullRoutePoints.isNotEmpty) {
      final offMeters = _perpDistanceToRouteMeters(livelat, livelong);
      if (offMeters < _offRouteThresholdMeters) {
        // Back on (or near) the route — reset the strike counter. The
        // trim-per-tick is already keeping the polyline smooth.
        _offRouteStrikes = 0;
        return;
      }

      // Driver is off-route on this fix. Count the strike.
      _offRouteStrikes++;
      if (_offRouteStrikes < _offRouteStrikesRequired) {
        // Not confirmed yet — wait for the next fix before spending a
        // Directions API call. Keep the old polyline visible so the UI
        // doesn't flicker for transient GPS noise.
        return;
      }

      // Hard throttle — one reroute per 10 s max even if the driver
      // bounces on/off the route repeatedly.
      final int nowMs = DateTime.now().millisecondsSinceEpoch;
      if (nowMs - _lastRerouteEpochMs < _minRerouteIntervalMs) {
        return;
      }

      // Coalesce — if a previous reroute is still in flight, don't fire
      // another. The Directions callback will replace the cached route
      // and _offRouteStrikes will reset on the next "back on route" fix.
      if (_rerouteInFlight) {
        return;
      }

      // Confirmed off-route. Fall through and refetch the route.
      print('[route] confirmed off-route (${offMeters.toStringAsFixed(0)}m, '
          '$_offRouteStrikes strikes) — rerouting');
      _lastRerouteEpochMs = nowMs;
      _offRouteStrikes = 0;
    }
    _rerouteInFlight = true;
    _routePhase = desiredPhase;
    _lastRouteDrawTime = DateTime.now();
    _lastRouteLat = livelat;
    _lastRouteLng = livelong;
    // Seed live location from API model if socket hasn't pushed yet
    if (livelat == 0 || livelong == 0) {
      final detail = vihicalDriverDetailApiController
          .vihicalDriverDetailModel?.acceptedDDetail;
      final dLat = double.tryParse(detail?.latitude ?? '') ?? 0;
      final dLng = double.tryParse(detail?.longitude ?? '') ?? 0;
      if (dLat != 0 && dLng != 0) {
        livelat = dLat;
        livelong = dLng;
      }
    }

    if (timervarable) {
      // Seed latitudedrop/longitudedrop from droppointstartscreen if still missing
      if ((latitudedrop == 0 || longitudedrop == 0) &&
          droppointstartscreen.isNotEmpty) {
        latitudedrop = droppointstartscreen.last.latitude;
        longitudedrop = droppointstartscreen.last.longitude;
      }
      // Ride started — driver to drop. Uses the default nav-blue palette
      // (#4285F4 line + #1A56C4 outline) so the visual matches the driver
      // app exactly.
      if (livelat != 0 &&
          livelong != 0 &&
          latitudedrop != 0 &&
          longitudedrop != 0) {
        polylines.clear();
        getDirections(
          lat1: PointLatLng(livelat, livelong),
          lat2: PointLatLng(latitudedrop, longitudedrop),
        );
      }
    } else {
      // Driver coming to pickup — same nav-blue palette as the drop leg.
      if (livelat != 0 && livelong != 0) {
        polylines.clear();
        getDirections(
          lat1: PointLatLng(livelat, livelong),
          lat2: PointLatLng(widget.lat, widget.long),
        );
      }
      // No fallback — don't draw pickup→drop while driver is on the way
    }
  }

  Future<void> _refreshRide() async {
    if (_isRefreshing || !mounted) return;
    if (mounted) setState(() => _isRefreshing = true);
    try {
      // Prefer IDs from the already-loaded model (authoritative), fall back to globals
      final existing = vihicalDriverDetailApiController
          .vihicalDriverDetailModel?.acceptedDDetail;
      final dId = existing?.dId?.toString().isNotEmpty == true
          ? existing!.dId!
          : driver_id;
      final rId = existing?.id?.toString().isNotEmpty == true
          ? existing!.id.toString()
          : request_id;

      final result =
          await vihicalDriverDetailApiController.vihicaldriverdetailapi(
        context: context,
        uid: useridgloable?.toString() ?? '',
        d_id: dId,
        request_id: rId,
      );
      if (!mounted) return;

      // Only navigate home if the server explicitly says the ride is gone.
      // Network errors / 5xx / empty uid → just stop the spinner, stay on screen.
      if (result == null || result['Result'] != true) {
        final msg = result?['message']?.toString().toLowerCase() ?? '';
        final rideGone = msg.contains('not found') ||
            msg.contains('no active') ||
            msg.contains('invalid request') ||
            msg.contains('no request');
        if (!rideGone) {
          // Transient failure — silently stay on screen
          if (mounted) setState(() => _isRefreshing = false);
          return;
        }
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(
              builder: (_) => BottomNavBarScreen(selectvihical: false)),
          (route) => false,
        );
        return;
      }

      final detail = vihicalDriverDetailApiController
          .vihicalDriverDetailModel?.acceptedDDetail;
      if (detail == null) {
        debugPrint('🟠 [CancelRetry] _refreshRide: acceptedDDetail is null — staying on screen');
        return;
      }

      final apiStatus = detail.status ?? "";
      debugPrint('🟠 [CancelRetry] _refreshRide: API status="$apiStatus" '
          'reqId=${detail.id} dId=${detail.dId}');

      // Sync globals to the authoritative cart-row id from the API. The
      // acceptvehrequest socket event seeds `request_id` with the booking
      // req_id, but mid-trip cancel / wait-charge / drop-change endpoints
      // expect the tbl_cart_vehicle PK. Without this, the first slide-to-
      // cancel after the driver accepts sends the wrong id and the backend
      // returns "Ride not found".
      final apiRid = detail.id?.toString() ?? '';
      if (apiRid.isNotEmpty && apiRid != request_id) {
        debugPrint('🟠 [CancelRetry] _refreshRide: syncing request_id '
            '$request_id → $apiRid');
        request_id = apiRid;
      }

      // Offline-cancel detection: status='4' = driver cancelled after accept,
      // status='9' = driver rejected at request stage. Both come from the
      // tbl_order_vehicle fallback in /vehicle_driver_detail when the cart
      // row was deleted by the cancel — common when the customer app was
      // backgrounded during the cancel and missed the socket event.
      if (isCancelledStatus(apiStatus)) {
        debugPrint(
            '🟠 [CancelRetry] _refreshRide: CANCELLED status detected — invoking navigateAfterDriverCancel');
        try {
          Get.find<UpcomingRequestController>()
              .allRequestDataModelupcoming
              .value = null;
        } catch (_) {}
        navigateAfterDriverCancel();
        return;
      }

      // Ride completed
      if (apiStatus == "8") {
        // Status 8 = fully settled — go home
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(
              builder: (_) => BottomNavBarScreen(selectvihical: false)),
          (route) => false,
        );
        return;
      }
      if (apiStatus == "7") {
        // Status 7 = ride ended — cash → details screen, online → payment screen
        if (_rideEndNavigated) return;
        _rideEndNavigated = true;
        final rId = detail.id?.toString() ?? request_id;
        final bType = detail.bookingType?.isNotEmpty == true
            ? detail.bookingType!
            : "taxi";
        final paymentLower = paymentname.trim().toLowerCase();
        final isCashOrWallet = paymentLower == 'cash' ||
            paymentLower.contains('wallet') ||
            paymentLower.isEmpty;
        if (isCashOrWallet) {
          Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
            MaterialPageRoute(
                builder: (_) => RideCompletedDetailsScreen(
                      requestId: rId,
                      bookingType: bType,
                    )),
            (route) => false,
          );
        } else {
          if (RideCompletePaymentScreen.isOpen) return;
          Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
            MaterialPageRoute(
                builder: (_) => RideCompletePaymentScreen(
                      requestId: rId,
                      bookingType: bType,
                    )),
            (route) => false,
          );
        }
        return;
      }

      if (apiStatus == "5" || apiStatus == "6" || apiStatus == "3") {
        setState(() {
          if (_socketStatus != "3")
            _liveDistanceKm = 0; // reset stale pickup distance
          _socketStatus = "3";
          timervarable = true;
        });
      } else if (apiStatus == "2") {
        // Always use server values — stale globals from a previous ride must not bleed in.
        final apiExtratime = detail.totMinute?.toString() ?? "1";
        if (apiExtratime.isNotEmpty) extratime = apiExtratime;
        // Use double.tryParse — the API serializes tot_minute as a number
        // ('5' or '5.0'), and int.tryParse('5.0') returns null and we'd fall
        // back to 1 (60 s instead of 300 s).
        freeWaitSeconds = ((double.tryParse(extratime) ?? 1) * 60).round();
        if (detail.driverWaitPrice != null) {
          driverWaitPricePerMin = detail.driverWaitPrice!.toDouble();
        }
        // Always sync arrivedAtUtc from the server timestamp so the timer is
        // anchored to the actual arrival, not a stale value from a previous ride.
        if (detail.arrivedAtUtc != null) {
          arrivedAtUtc = DateTime.fromMillisecondsSinceEpoch(
              detail.arrivedAtUtc! * 1000,
              isUtc: true);
        } else {
          arrivedAtUtc ??= DateTime.now().toUtc();
        }
        // If the saved wait-timer belongs to a different ride, discard it
        // so the countdown restarts from the correct arrival time.
        if (waitTimerRequestId.isNotEmpty && waitTimerRequestId != request_id) {
          waitTimerRemainingSeconds = -1;
          waitTimerRequestId = "";
          extraststus = "";
        }
        setState(() => _socketStatus = "2");
        _snapSheetToArrived();
      } else if (apiStatus == "1") {
        setState(() => _socketStatus = "1");
      }

      // Refresh driver position
      final dLat = double.tryParse(detail.latitude ?? '') ?? 0;
      final dLng = double.tryParse(detail.longitude ?? '') ?? 0;
      if (dLat != 0 && dLng != 0) {
        livelat = dLat;
        livelong = dLng;
        if (imagenetwork.isNotEmpty) {
          updatemarker(LatLng(livelat, livelong), "destination", imagenetwork,
              heading: _driverHeading);
        }
      }
      _drawRoute();
      Future.delayed(
          const Duration(milliseconds: 400), _fitBoundsToShowPickupAndDrop);

      // Force reconnect socket and re-register all listeners
      socketConnect(force: true);

      // Show success snackbar only when still on this screen
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_outline,
                    color: Colors.black87, size: 20),
                const SizedBox(width: 10),
                Text(
                  'Ride status refreshed'.tr,
                  style: TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFE7C334),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
        );
      }
    } catch (e) {
      print('_refreshRide error: $e');
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  // late IO.Socket socket;
  socketConnect({bool force = false}) async {
    if (mounted) setState(() {});
    if (_socketListenersRegistered && !force) return;

    // Remove ALL stale listeners before re-registering
    socket.off('Ride_Complete_Notify');
    socket.off('V_Driver_Location$useridgloable');
    socket.off('Vehicle_D_IAmHere');
    socket.off('Vehicle_Accept_Cancel$useridgloable');
    socket.off('Vehicle_Ride_Start_End$useridgloable');
    socket.off('Vehicle_Ride_OTP');
    socket.off('Vehicle_Ride_Payment$useridgloable');
    socket.off('New_Chat$useridgloable');
    // Reset traffic-data guard so the first event of a fresh session isn't skipped.
    _etaHasTrafficData = false;
    // Force re-registration so the chat listener attaches to the
    // freshly-cleaned socket.
    _chatListenerRegistered = false;
    socket.off('connect');
    socket.off('disconnect');
    socket.off('connect_error');

    if (!socket.connected) {
      // Disconnect fully first to clear any stale connection state
      try {
        socket.disconnect();
      } catch (_) {}
      socket.connect();
    }

    _socketListenersRegistered = true;
    _connectSocket();
  }

  _connectSocket() async {
    if (mounted) setState(() {});
    socket.onConnect((data) {
      debugPrint('[socket] Connected (driverdetail)');
      // Join customer room on every connect/reconnect
      socket.emit("join_customer_room", {"customer_id": useridgloable});
      debugPrint('[socket] Joined customer room: $useridgloable');
      // Refresh ride state — may have missed events while disconnected.
      if (mounted) _refreshRide();
    });
    socket
        .onConnectError((data) => debugPrint('[socket] Connect error: $data'));
    socket.onDisconnect(
        (data) => debugPrint('[socket] Disconnected (driverdetail)'));

    // Ride_Complete_Notify = status 8 (fully settled) — show rating
    socket.on('Ride_Complete_Notify', (data) {
      debugPrint('[socket] Ride_Complete_Notify: $data');
      if (!mounted) return;
      final requestId = data?["cart_id"]?.toString() ??
          data?["request_id"]?.toString() ??
          request_id;
      final dId = data?["d_id"]?.toString() ??
          data?["driver_id"]?.toString() ??
          driver_id;
      // Only handle if this event is for the current ride
      if (requestId.isNotEmpty && requestId != request_id.toString()) {
        debugPrint(
            '[socket] Ride_Complete_Notify for different ride ($requestId vs $request_id), ignoring');
        return;
      }
      ridecompleterequestid = requestId;
      driver_id = dId;
      Get.offAll(() => BottomNavBarScreen(selectvihical: false));
      Future.delayed(const Duration(milliseconds: 500), () {
        if (requestId.isNotEmpty) {
          rateBottomSheet(requestId: requestId, driverId: dId);
        }
      });
    });

    // ── Route-deviation alert ──
    // Backend (driver_rides.js update_latlon) fires this when the driver's
    // position diverges far from the direct pickup→drop line. Surface the
    // support phone/email so the customer can decide whether to escalate.
    // The popup itself is re-entrant-safe via RouteDeviationDialog._isShowing.
    socket.on('route_deviation_alert', (data) {
      if (!mounted) return;
      if (data is! Map) return;
      final eventRideId = data['ride_id']?.toString() ?? '';
      // Ignore stale alerts emitted for an older ride if the screen got reused.
      if (eventRideId.isNotEmpty &&
          request_id.toString().isNotEmpty &&
          eventRideId != request_id.toString()) {
        return;
      }
      RouteDeviationDialog.show(
        context,
        supportPhone: (data['support_phone'] ?? '').toString(),
        supportEmail: (data['support_email'] ?? '').toString(),
        rideId: eventRideId,
      );
    });

    _addMarker(LatLng(widget.lat, widget.long), "origin",
        BitmapDescriptor.defaultMarker);
    if (latitudedrop != 0 && longitudedrop != 0) {
      _addDropMarker(LatLng(latitudedrop, longitudedrop));
    }

    // Seed driver position from API model so the initial polyline
    // (driver → pickup) can be drawn before the first socket push.
    if (livelat == 0 || livelong == 0) {
      final detail = vihicalDriverDetailApiController
          .vihicalDriverDetailModel?.acceptedDDetail;
      final dLat = double.tryParse(detail?.latitude ?? '') ?? 0;
      final dLng = double.tryParse(detail?.longitude ?? '') ?? 0;
      if (dLat != 0 && dLng != 0) {
        livelat = dLat;
        livelong = dLng;
        // Prefer profile image, fall back to vehicle image
        if (imagenetwork.isEmpty) {
          final profile = detail?.profileImage ?? '';
          final vehicle = detail?.vehicleImage ?? '';
          final imgPath = profile.isNotEmpty ? profile : vehicle;
          if (imgPath.isNotEmpty) {
            imagenetwork = Config.fullImageUrl(imgPath);
          }
        }
        if (imagenetwork.isNotEmpty) {
          updatemarker(LatLng(livelat, livelong), "destination", imagenetwork,
              heading: _driverHeading);
        } else {
          // No image available — use default asset marker
          _addMarker(LatLng(livelat, livelong), "destination",
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue));
        }
      }
    }

    Future.delayed(
        const Duration(milliseconds: 600), _fitBoundsToShowPickupAndDrop);
    Future.delayed(const Duration(milliseconds: 800), () {
      if (_socketStatus != "2") _drawRoute();
    });

    print("999999:-- ${useridgloable}");

    // socket.on('test_Driver_Location$useridgloable', (test_Driver_Location) {
    //   print("++++++ /test_Driver_Location/ ++++ :---  $test_Driver_Location");
    // });
    socket.on('V_Driver_Location$useridgloable', (V_Driver_Location) {
      if (!mounted) return;
      debugPrint(
          '[socket] V_Driver_Location: d_id=${V_Driver_Location["d_id"]}, lat=${V_Driver_Location["driver_location"]["latitude"]}, lng=${V_Driver_Location["driver_location"]["longitude"]}');
      // Only update imagenetwork if socket sends a non-empty image — otherwise
      // keep the one loaded at ride start so the marker icon is never lost.
      final incomingImg = Config.fullImageUrl(
          V_Driver_Location["driver_location"]["image"]?.toString());
      if (incomingImg.isNotEmpty) {
        imagenetwork = incomingImg;
      }
      debugPrint('[socket] imagenetwork: $imagenetwork');

      if (driver_id == V_Driver_Location["d_id"].toString()) {
        print("SuccessFully111");

        // Parse the raw position from the server.
        final double rawLat = double.tryParse(
                V_Driver_Location["driver_location"]["latitude"]?.toString() ??
                    '') ??
            livelat;
        final double rawLng = double.tryParse(
                V_Driver_Location["driver_location"]["longitude"]?.toString() ??
                    '') ??
            livelong;

        // ── GPS Oscillation Pre-filter ─────────────────────────────────────
        // Stationary-driver multipath: the device GPS alternates between 2-3
        // phantom satellite-fix positions (15-25 m apart) without the driver
        // moving at all.  Signature: current raw ≈ position 2 packets ago,
        // but the intermediate packet was far away (A-B-A, C-B-C, etc.).
        // When detected, feed the midpoint of current and 1-ago to the Kalman
        // filter so it sees a stable position and quickly converges, letting
        // standstill detection freeze the marker.
        _rawGpsHistory.add(LatLng(rawLat, rawLng));
        if (_rawGpsHistory.length > _rawGpsHistLen) _rawGpsHistory.removeAt(0);

        double kfInputLat = rawLat;
        double kfInputLng = rawLng;
        if (_rawGpsHistory.length >= 3) {
          final curr  = _rawGpsHistory.last;
          final prev1 = _rawGpsHistory[_rawGpsHistory.length - 2];
          final prev2 = _rawGpsHistory[_rawGpsHistory.length - 3];
          final dCurrPrev2 = _metersBetween(
              prev2.latitude, prev2.longitude, curr.latitude, curr.longitude);
          final dCurrPrev1 = _metersBetween(
              prev1.latitude, prev1.longitude, curr.latitude, curr.longitude);
          final dPrev1Prev2 = _metersBetween(
              prev2.latitude, prev2.longitude, prev1.latitude, prev1.longitude);
          // A-B-A: current ≈ 2-ago (<5 m) but consecutive packets are far apart
          if (dCurrPrev2 < 5.0 && dCurrPrev1 > 10.0 && dPrev1Prev2 > 10.0) {
            kfInputLat = (rawLat + prev1.latitude) / 2;
            kfInputLng = (rawLng + prev1.longitude) / 2;
            debugPrint('[gps-osc] A-B-A detected (${dCurrPrev2.toStringAsFixed(1)} m / '
                '${dCurrPrev1.toStringAsFixed(1)} m) → midpoint');
          }
        }

        // Kalman-filter the (pre-filtered) position before anything else. This
        // absorbs GPS jitter. Visual only — ETA/distance below still use raw.
        final filtered = _kalmanFilter(kfInputLat, kfInputLng);
        final double targetLat = filtered.latitude;
        final double targetLng = filtered.longitude;

        print("****livelat****:-- ${targetLat}");
        print("****livelong****:-- ${targetLng}");

        // Use server-provided ETA from Google Distance Matrix (includes traffic)
        final eta = V_Driver_Location["eta"];
        if (eta != null) {
          final bool hasTraffic = eta["has_traffic_data"] == true ||
              eta["source"]?.toString() == 'google_distance_matrix';
          // Skip quick-echo ETAs once a traffic-data result has been applied —
          // the backend fires two events per location update and the quick echo
          // (no traffic data) always arrives first with stale numbers.
          if (!hasTraffic && _etaHasTrafficData) {
            // better data already applied; ignore this echo
          } else {
            if (hasTraffic) _etaHasTrafficData = true;
            final etaMin = eta["eta_minutes"];
            final etaText = eta["eta_text"]?.toString() ?? '';
            final distText = eta["distance_text"]?.toString() ?? '';
            final distKm =
                double.tryParse(eta["distance_km"]?.toString() ?? '');
            if (etaMin != null) {
              final etaMinStr = etaMin.toString();
              // Don't overwrite a non-zero minute with "0" — matches driver
              // app's behaviour of keeping the last meaningful value.
              if (!_isZeroish(etaMinStr)) {
                _liveEtaMin = etaMinStr;
                driverToPickupMin = int.tryParse(etaMinStr) ?? 0;
              }
            }
            if (distKm != null && distKm > 0) {
              _liveDistanceKm = distKm;
            }
            if (etaText.isNotEmpty && !_isZeroish(etaText)) {
              _liveEtaText = etaText;
            }
            if (distText.isNotEmpty && !_isZeroish(distText)) {
              _liveDistanceText = distText;
            }
          }
        } else {
          // Fallback: Haversine estimate if server doesn't send ETA. Use the
          // fresh target — not the interpolated live position — so ETA reflects
          // the latest known driver location. Compute even after arrival
          // (status "2") so the Distance tile keeps showing the driver→pickup
          // gap (matches the driver app, which always renders this number).
          if (timervarable && latitudedrop != 0 && longitudedrop != 0) {
            final km =
                _haversineKm(targetLat, targetLng, latitudedrop, longitudedrop);
            driverToDropKm = km * 1.3;
            driverToDropMin = (driverToDropKm / 30 * 60).ceil();
            _liveEtaMin = driverToDropMin.clamp(1, 999).toString();
            _liveDistanceKm = km;
          } else {
            final km =
                _haversineKm(targetLat, targetLng, widget.lat, widget.long);
            driverToPickupKm = km * 1.3;
            driverToPickupMin = (driverToPickupKm / 30 * 60).ceil();
            _liveEtaMin = driverToPickupMin.clamp(1, 999).toString();
            _liveDistanceKm = km;
          }
        }

        // Backend may send an `eta` object with `eta_minutes: 0` / `eta_text:
        // "0 min"` once the driver is within a sub-minute distance. The zero
        // filter above rightly refuses to overwrite a real value, but on a
        // freshly-opened customer screen there is no prior real value to keep
        // — both `_liveEtaText` and `_liveEtaMin` stay empty and the render
        // falls through to `$tot_time min` (the unrelated wait-time field,
        // typically 0). Derive an ETA from the known distance using the same
        // 30 km/h × 1.3 road factor the Haversine branch above uses, with a
        // floor of 1 min — matches the driver app, which always displays at
        // least 1 min via its `_isZeroish` filter retaining the last value.
        if (_liveEtaText.isEmpty && _liveEtaMin.isEmpty) {
          double kmForEta;
          if (_liveDistanceKm > 0) {
            kmForEta = _liveDistanceKm;
          } else if (timervarable && latitudedrop != 0 && longitudedrop != 0) {
            kmForEta =
                _haversineKm(targetLat, targetLng, latitudedrop, longitudedrop);
          } else {
            kmForEta =
                _haversineKm(targetLat, targetLng, widget.lat, widget.long);
          }
          final derivedMin =
              (kmForEta * 1.3 / 30.0 * 60.0).ceil().clamp(1, 999);
          _liveEtaMin = derivedMin.toString();
        }

        // Store Google Maps URL from server
        final mapsUrl = V_Driver_Location["google_maps_url"]?.toString() ?? '';
        if (mapsUrl.isNotEmpty) _liveGoogleMapsUrl = mapsUrl;

        // Parse the heading. Only honor it when the server actually sends a
        // valid number — stationary updates often omit it, and overwriting
        // with null would reset the marker to 0° and flicker.
        final headingRaw =
            V_Driver_Location["driver_location"]["heading"]?.toString();
        final parsedHeading =
            headingRaw != null ? double.tryParse(headingRaw) : null;
        final double? nextHeading =
            (parsedHeading != null && parsedHeading.isFinite)
                ? parsedHeading
                : null;

        // Proximity rings: show two concentric circles around the next
        // destination when the driver is within 500 m of it. The
        // destination depends on the ride phase:
        //
        //   • status "2" (arrived at pickup) → hide rings entirely.
        //   • status "3" (in-progress, heading to drop) → rings around
        //     the DROP location, computed from driver→drop distance.
        //   • otherwise (on the way to pickup) → rings around the
        //     PICKUP location, computed from driver→pickup distance.
        //
        // _liveDistanceKm is updated by the server ETA or Haversine fallback
        // each socket tick. It is reset to 0 on phase transition so stale
        // pickup distances don't trigger drop circles immediately.
        if (_socketStatus == "2") {
          // Arrived at pickup — no rings.
          _updateProximityCircles(center: null);
          // Reset the haptic latch so when the drop phase begins and
          // the driver gets close to the destination, the haptic fires
          // again instead of staying suppressed.
          _nearbyHapticFired = false;
        } else if (_socketStatus == "3") {
          // In-progress: rings around the drop.
          if (latitudedrop != 0 && longitudedrop != 0) {
            // Use live server distance (same source as ETA text) so the
            // threshold matches what's shown to the customer, not a raw
            // Haversine point-to-point estimate.
            final isNearDrop = _liveDistanceKm > 0 && _liveDistanceKm <= 0.2;
            if (isNearDrop && !_nearbyHapticFired) {
              _nearbyHapticFired = true;
              HapticFeedback.mediumImpact();
              Future.delayed(const Duration(milliseconds: 300),
                  () => HapticFeedback.mediumImpact());
              Future.delayed(const Duration(milliseconds: 600),
                  () => HapticFeedback.mediumImpact());
            } else if (!isNearDrop && _nearbyHapticFired) {
              _nearbyHapticFired = false;
            }
            _updateProximityCircles(
              center: isNearDrop ? LatLng(latitudedrop, longitudedrop) : null,
            );
          } else {
            _updateProximityCircles(center: null);
          }
        } else {
          // On the way to pickup: rings around the pickup pin.
          // _liveDistanceKm > 0 guards against the 0 initial value
          // before the first packet's distance has been computed.
          final isNearPickup = _liveDistanceKm > 0 && _liveDistanceKm <= 0.2;
          if (isNearPickup && !_nearbyHapticFired) {
            _nearbyHapticFired = true;
            HapticFeedback.mediumImpact();
            Future.delayed(const Duration(milliseconds: 300),
                () => HapticFeedback.mediumImpact());
            Future.delayed(const Duration(milliseconds: 600),
                () => HapticFeedback.mediumImpact());
          } else if (!isNearPickup && _nearbyHapticFired) {
            _nearbyHapticFired = false;
          }
          _updateProximityCircles(
            center: isNearPickup ? LatLng(widget.lat, widget.long) : null,
          );
        }

        if (mounted) setState(() {});
        _sheetVersion.value++;

        // Pickup pin is static — only add once to avoid async PNG decode
        // (assets/pickup.png) on every socket packet.
        if (!_pickupMarkerAdded) {
          _addMarker(LatLng(widget.lat, widget.long), "origin",
              BitmapDescriptor.defaultMarker);
        }

        // Warm up the driver icon cache on the very first fix so the tween
        // ticks that follow have bytes to render with.
        if (!_hasFirstFix && imagenetwork.isNotEmpty) {
          updatemarker(
              LatLng(targetLat, targetLng), "destination", imagenetwork,
              heading: nextHeading);
        }

        // Hand off to the smooth interpolator — the animation tick will
        // slide the marker, update livelat/livelong, and move the 3D camera.
        _animateDriverTo(targetLat, targetLng, nextHeading);

        // Don't redraw route once captain has arrived (status "2")
        if (_socketStatus != "2") _drawRoute();

        // Fit map bounds to show driver, pickup, and drop locations
        Future.delayed(
            const Duration(milliseconds: 600), _fitBoundsToShowPickupAndDrop);
      } else {
        print("111111:- (${driver_id})");
        print("222222:- (${V_Driver_Location["d_id"]})");
        print("UnSuccessFully111");
      }
    });

    socket.on('Vehicle_D_IAmHere', (Vehicle_D_IAmHere) {
      if (!mounted) return;
      debugPrint('[socket] Vehicle_D_IAmHere: $Vehicle_D_IAmHere');
      print("Vehicle_D_IAmHere id: ${Vehicle_D_IAmHere["c_id"]}");
      print("userid: $useridgloable");

      // Only process if this event is for the current user
      if (Vehicle_D_IAmHere["c_id"] != useridgloable.toString()) {
        print("Not Done — event not for this user");
        return;
      }

      print("Done Done");

      tot_time = Vehicle_D_IAmHere["pickuptime"].toString();
      extratime = Vehicle_D_IAmHere["pickuptime"].toString();
      tot_secound = "0";
      waitTimerRemainingSeconds =
          -1; // fresh arrival — start countdown from scratch
      waitTimerRequestId = "";
      extraststus = ""; // clear any leftover "Time's up" from a previous ride

      // Always update freeWaitSeconds from the socket payload so it stays
      // in sync with what the driver and backend computed (driver_wait_time × 60).
      // Only update arrivedAtUtc if not already set — prevents resetting an
      // in-progress timer when the same event fires a second time.
      final rawFree = Vehicle_D_IAmHere["free_wait_seconds"];
      if (rawFree != null) {
        freeWaitSeconds = (rawFree as num).toInt();
      } else if (extratime.isNotEmpty) {
        // Use double.tryParse — the API serializes tot_minute as a number
        // ('5' or '5.0'), and int.tryParse('5.0') returns null and we'd fall
        // back to 1 (60 s instead of 300 s).
        freeWaitSeconds = ((double.tryParse(extratime) ?? 1) * 60).round();
      }
      // Backend enriches the relayed payload with driver_wait_price so the
      // customer UI can show "₹X/min after free wait" — falls back to 0 when
      // the field is missing (older backend deploys), in which case the rate
      // hint stays hidden.
      final rawWaitPrice = Vehicle_D_IAmHere["driver_wait_price"];
      if (rawWaitPrice != null) {
        driverWaitPricePerMin = (rawWaitPrice is num)
            ? rawWaitPrice.toDouble()
            : double.tryParse(rawWaitPrice.toString()) ?? 0;
      }
      if (arrivedAtUtc == null) {
        final rawTs = Vehicle_D_IAmHere["arrived_at_utc"];
        if (rawTs != null) {
          arrivedAtUtc = DateTime.fromMillisecondsSinceEpoch(
              (rawTs as num).toInt() * 1000,
              isUtc: true);
        } else {
          // Backend not yet updated — derive from current time as best-effort
          arrivedAtUtc = DateTime.now().toUtc();
        }
      }

      print("Vehicle_D_IAmHere_pickuptime: ${Vehicle_D_IAmHere["pickuptime"]}");
      print("Vehicle_D_IAmHere_pickuptime tot_time: ${tot_time}");
      print("Vehicle_D_IAmHere_pickuptime tot_time: ${extratime}");

      driveridloader == false;

      // If already on DriverDetailScreen with status "2", just refresh
      // the banner — don't push a new screen
      if (_socketStatus == "2") {
        _arrivedBannerVersion.value++;
        return;
      }

      _setSocketStatus("2");
      setState(() => polylines.clear());
      _startCustomerLocationSharing();

      // Strong arrived haptic — driver is here!
      if (!_arrivedHapticFired) {
        _arrivedHapticFired = true;
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 200),
            () => HapticFeedback.heavyImpact());
        Future.delayed(const Duration(milliseconds: 400),
            () => HapticFeedback.heavyImpact());
        Future.delayed(const Duration(milliseconds: 700),
            () => HapticFeedback.heavyImpact());
      }

      // Force banner rebuild AFTER all globals are updated
      _arrivedBannerVersion.value++;

      globalDriverAcceptClass.driverdetailfunction(
          lat: widget.lat,
          long: widget.long,
          d_id: Vehicle_D_IAmHere["uid"].toString(),
          request_id: Vehicle_D_IAmHere["request_id"].toString(),
          context: context,
          skipGetBack: true);
    });

    socket.on('Vehicle_Accept_Cancel${useridgloable}', (Vehicle_Accept_Cancel) {
      if (!mounted) return;
      debugPrint(
          '[socket] Vehicle_Accept_Cancel: $Vehicle_Accept_Cancel, request_id: $request_id');
      final cancelRequestId =
          Vehicle_Accept_Cancel?["request_id"]?.toString() ?? '';
      final cancelDriverId = Vehicle_Accept_Cancel?["d_id"]?.toString() ?? '';
      print("++++++ /request_id new/ ++++ :---  $cancelRequestId");

      // Accept if request_id matches OR d_id matches our current driver.
      // The server sometimes sends a stale request_id but the d_id is always
      // correct — using d_id as a fallback prevents missed cancellations.
      final requestIdMatches =
          cancelRequestId.isEmpty || cancelRequestId == request_id.toString();
      final driverIdMatches =
          cancelDriverId.isNotEmpty && cancelDriverId == driver_id.toString();

      if (!requestIdMatches && !driverIdMatches) {
        print(
            ">>>>>OOOOOOPPPPPP<<<<<<<::: cancel is for a different ride, ignoring");
        return;
      }
      // Tear down all socket listeners and reset connection state before
      // navigating away — mirrors the gradient button cancel flow so stale
      // events (V_Driver_Location, etc.) don't keep firing after we leave.
      socket.off('acceptvehrequest$useridgloable');
      socket.off('Vehicle_D_IAmHere');
      socket.off('V_Driver_Location$useridgloable');
      socket.off('Vehicle_Accept_Cancel$useridgloable');
      socket.off('Vehicle_Ride_Start_End$useridgloable');
      socket.off('Vehicle_Ride_OTP');
      socket.off('Vehicle_Ride_Payment$useridgloable');
      socket.off('Ride_Complete_Notify');
      resetSocketState();
      Get.find<UpcomingRequestController>().allRequestDataModelupcoming.value =
          null;
      _navigateAfterDriverCancel();
    });

    // ride_cancelled — emitted when driver cancels an active/in-progress ride
    socket.off('ride_cancelled');
    socket.on('ride_cancelled', (data) {
      if (!mounted) return;
      final eventReqId = data?['request_id']?.toString() ?? '';
      if (eventReqId.isNotEmpty && eventReqId != request_id.toString()) return;
      debugPrint('[socket] ride_cancelled received — navigating home');
      socket.off('acceptvehrequest$useridgloable');
      socket.off('Vehicle_D_IAmHere');
      socket.off('V_Driver_Location$useridgloable');
      socket.off('Vehicle_Accept_Cancel$useridgloable');
      socket.off('Vehicle_Ride_Start_End$useridgloable');
      socket.off('Vehicle_Ride_OTP');
      socket.off('Vehicle_Ride_Payment$useridgloable');
      socket.off('Ride_Complete_Notify');
      socket.off('ride_cancelled');
      resetSocketState();
      Get.find<UpcomingRequestController>().allRequestDataModelupcoming.value = null;
      _navigateAfterDriverCancel();
    });

    socket.on('Vehicle_Ride_Start_End$useridgloable', (Vehicle_Ride_Start_End) {
      if (!mounted) return;
      debugPrint('[socket] Vehicle_Ride_Start_End: $Vehicle_Ride_Start_End');
      if (Vehicle_Ride_Start_End is! Map) return;

      final uid = Vehicle_Ride_Start_End["uid"]?.toString();
      final status = Vehicle_Ride_Start_End["status"]?.toString();
      final totMin = Vehicle_Ride_Start_End["tot_min"]?.toString();
      final totHour = Vehicle_Ride_Start_End["tot_hour"]?.toString();

      print(
          "Vehicle_Ride_Start_End - uid: $uid, status: $status, driver_id: $driver_id");

      if (driver_id == uid) {
        print("Driver matched - handling status: $status");

        // Update time values
        if (totMin != null) totaldropmint = totMin;
        if (totHour != null) totaldrophour = totHour;

        if (status == "5" || status == "6") {
          // Ride started - update UI from socket data only (no API re-call)
          print("Ride started - staying on DriverDetailScreen");
          if (mounted) {
            // Get drop points from the event if available
            if (Vehicle_Ride_Start_End["drop_list"] != null) {
              droppointstartscreen.clear();
              final dropList = Vehicle_Ride_Start_End["drop_list"] as List;
              for (var drop in dropList) {
                final dLat =
                    double.tryParse(drop["latitude"]?.toString() ?? '');
                final dLng =
                    double.tryParse(drop["longitude"]?.toString() ?? '');
                if (dLat != null && dLng != null) {
                  droppointstartscreen.add(PointLatLng(dLat, dLng));
                }
              }
              // Seed latitudedrop/longitudedrop from the final drop if not set
              if (droppointstartscreen.isNotEmpty &&
                  (latitudedrop == 0 || longitudedrop == 0)) {
                latitudedrop = droppointstartscreen.last.latitude;
                longitudedrop = droppointstartscreen.last.longitude;
              }
            }

            timervarable = (status == "5");
            waitTimerRemainingSeconds = -1; // ride started — clear wait timer
            waitTimerRequestId = "";
            arrivedAtUtc = null; // clear wait timer UTC anchor
            driverToDropKm =
                0.0; // will be computed from next V_Driver_Location
            driverToDropMin = 0;
            // Stop the wait timer before transitioning so it doesn't
            // call setState after TimerScreen is disposed
            otpstatus = true;
            // Show ride started popup only once per ride
            if (status == "5" && !_rideStartedPopupShown) {
              _rideStartedPopupShown = true;
              RideStartedPopup.show(context, onDismiss: () {});
            }
            // Drive status from socket — no API needed
            _setSocketStatus("3");
            _stopCustomerLocationSharing(); // driver moving — no need to share position anymore

            // Add drop marker when ride starts
            if (latitudedrop != 0 && longitudedrop != 0) {
              _addDropMarker(LatLng(latitudedrop, longitudedrop));
            }

            // Update polyline to show driver to drop location
            _drawRoute();

            // Update map bounds to show driver to drop
            Future.delayed(const Duration(milliseconds: 800),
                _fitBoundsToShowPickupAndDrop);
          }
        } else if (status == "7") {
          // Status 7 = ride ended
          print("Status 7 — navigating based on payment type");
          if (mounted && !_rideEndNavigated) {
            _rideEndNavigated = true;
            if (Get.isBottomSheetOpen == true) Get.back();
            final detail = vihicalDriverDetailApiController
                .vihicalDriverDetailModel?.acceptedDDetail;
            final rId = detail?.id?.toString().isNotEmpty == true
                ? detail!.id.toString()
                : request_id;
            final bType = detail?.bookingType?.isNotEmpty == true
                ? detail!.bookingType!
                : "taxi";
            final paymentLower = paymentname.trim().toLowerCase();
            final isCashOrWallet = paymentLower == 'cash' ||
                paymentLower.contains('wallet') ||
                paymentLower.isEmpty;

            // Keep the global socket alive through navigation so it receives
            // Ride_Complete_Notify (status 8) after map_screen is disposed.
            ridecompleterequestid = rId;
            keepSocketAlive = true;
            _ensureSocketJoined();

            if (isCashOrWallet) {
              Get.offAll(() => RideCompletedDetailsScreen(
                    requestId: rId,
                    bookingType: bType,
                  ));
            } else {
              if (!RideCompletePaymentScreen.isOpen) {
                Get.offAll(() => RideCompletePaymentScreen(
                      requestId: rId,
                      bookingType: bType,
                    ));
              }
            }
          }
        }
      }
    });

    // Listen for OTP status updates
    socket.on('Vehicle_Ride_OTP', (Vehicle_Ride_OTP) {
      if (!mounted) return;
      debugPrint('[socket] Vehicle_Ride_OTP: $Vehicle_Ride_OTP');
      if (Vehicle_Ride_OTP is! Map) return;

      final cId = Vehicle_Ride_OTP["c_id"]?.toString();

      if (useridgloable.toString() == cId) {
        if (mounted) {
          setState(() {
            otpstatus = Vehicle_Ride_OTP["status"] ?? false;
          });
          print("OTP status updated: $otpstatus");
        }
      }
    });

    // Listen for payment updates
    socket.on('Vehicle_Ride_Payment$useridgloable', (Vehicle_Ride_Payment) {
      if (!mounted) return;
      debugPrint('[socket] Vehicle_Ride_Payment: $Vehicle_Ride_Payment');
      if (Vehicle_Ride_Payment is! Map) return;

      // Extract the price_list once and guard its shape. Helper coerces any
      // incoming value (num, String, null) to num with a safe fallback so
      // the assignment to a non-nullable `num` global doesn't crash on a
      // String-typed price from the backend.
      final rawPriceList = Vehicle_Ride_Payment["price_list"];
      final Map priceList = rawPriceList is Map ? rawPriceList : const {};

      num _asNum(dynamic v, num fallback) {
        if (v == null) return fallback;
        if (v is num) return v;
        return num.tryParse(v.toString()) ?? fallback;
      }

      setState(() {
        total = _asNum(priceList["tot_price"], total);
        finaltotal = _asNum(priceList["final_price"], finaltotal);
        coupontotal = _asNum(priceList["coupon_amount"], coupontotal);
        additionaltotal = _asNum(priceList["addi_time_price"], additionaltotal);
        whthercharge = _asNum(priceList["weather_price"], whthercharge);
        platformfee = _asNum(priceList["platform_fee"], platformfee);
        additionaltime = priceList["addi_time"] ?? additionaltime;

        // Get cash payment ID
        final paymentData = Vehicle_Ride_Payment["payment_data"];
        if (paymentData is List && paymentData.isNotEmpty) {
          final first = paymentData[0];
          if (first is Map) {
            cashId = first['id'] ?? 0;
          }
        }
      });
      print(
          "Payment details updated - finaltotal: $finaltotal, cashId: $cashId");
    });

    // Auto-open chat as a bottom sheet when the driver sends a message.
    // The server emits New_Chat$customerId on the shared socket — we
    // listen on that and pop the ChatScreen as a draggable sheet so the
    // customer can reply without leaving the ride map. Mirrors the
    // driver app's _openChatBottomSheet pattern. Idempotent: subsequent
    // messages while the sheet is already open are absorbed by the
    // _chatSheetOpen throttle in _openChatBottomSheet.
    if (!_chatListenerRegistered) {
      _chatListenerRegistered = true;
      final customerChatEvent = 'New_Chat$useridgloable';
      socket.off(customerChatEvent);
      socket.on(customerChatEvent, (dynamic _) {
        if (!mounted) return;
        debugPrint(
            '💬 [DriverDetail] $customerChatEvent received → opening chat sheet');
        _openChatBottomSheet();
      });
    }

    // Start sharing the customer's live GPS as soon as this screen is up.
    // DriverDetailScreen only loads after a driver accepts (status >= 1),
    // so by the time we get here the ride is "active" and the driver app
    // is the consumer that wants to see where the customer is moving.
    // The existing stop-on-status-3 path (line ~3200) and dispose path
    // (line ~3939) are unchanged — only the start window is widened.
    // Function is idempotent (cancels any existing stream before re-arming),
    // so this is safe even when the previous status-2 trigger fires later.
    _startCustomerLocationSharing();
  }

  VihicalCalculateController vihicalCalculateController =
      Get.put(VihicalCalculateController());
  AddVihicalCalculateController addVihicalCalculateController =
      Get.put(AddVihicalCalculateController());
  VihicalDriverDetailApiController vihicalDriverDetailApiController =
      Get.put(VihicalDriverDetailApiController());

  String themeForMap = "";

  mapThemeStyle({required context}) {
    final styleAsset = darkMode == true
        ? "assets/dark_mode_style.json"
        : "assets/light_mode_style.json";
    DefaultAssetBundle.of(context).loadString(styleAsset).then((value) {
      setState(() {
        themeForMap = value;
        // Only apply custom style in 3D mode; 2D uses default Google Maps look
        if (_is3DMode) {
          try {
            _mapController?.setMapStyle(value);
          } catch (_) {}
        }
      });
    });
  }

  void _navigateAfterDriverCancel() => navigateAfterDriverCancel();

  @override
  void initState() {
    super.initState();
    _DriverDetailScreenState.openChatSheet = () => _openChatBottomSheet();
    driverDetailOpenChatSheet = _DriverDetailScreenState.openChatSheet;
    _sheetController.addListener(() {
      if (_sheetController.isAttached && mounted) {
        setState(() => _sheetSize = _sheetController.size);
      }
    });

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );
    _slideController.forward();

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _rippleAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _rippleController, curve: Curves.easeOut),
    );

    // Smooth marker interpolation: 3.8s matches typical socket cadence
    // (3-5s), so the marker keeps moving without stopping between updates.
    _markerAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    )..addListener(_onMarkerAnimTick);
    // Route is trimmed smoothly every animation tick and refetched on-demand
    // only when the driver strays > 60m off the cached polyline, so no
    // periodic forced refresh is needed.

    WidgetsBinding.instance.addObserver(this);
    // Ensure shared socket is connected early and health monitor is running
    ensureCustomerSocketConnected();
    setState(() {});
    // livelat = 21.2420;
    // livelong = 72.8753;
    Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      mapThemeStyle(context: context);
      _addMarker(LatLng(widget.lat, widget.long), "origin",
          BitmapDescriptor.defaultMarker);
      if (latitudedrop != 0 && longitudedrop != 0) {
        _addDropMarker(LatLng(latitudedrop, longitudedrop));
      }
      // Resolve driver image — prefer socket-set imagenetwork, fall back to API model
      if (imagenetwork.isEmpty) {
        final detail = vihicalDriverDetailApiController
            .vihicalDriverDetailModel?.acceptedDDetail;
        final profile = detail?.profileImage ?? '';
        final vehicle = detail?.vehicleImage ?? '';
        final imgPath = profile.isNotEmpty ? profile : vehicle;
        if (imgPath.isNotEmpty) {
          imagenetwork = Config.fullImageUrl(imgPath);
        }
      }
      if (imagenetwork.isNotEmpty) {
        updatemarker(LatLng(livelat, livelong), "destination", imagenetwork,
            heading: _driverHeading);
      } else {
        _addMarker(LatLng(livelat, livelong), "destination",
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue));
      }
      // _drawRoute() is called once from _connectSocket at 800ms — skip here
    });

    // mapThemeStyle(context: context);
    // _addMarker(LatLng(widget.lat, widget.long), "origin", BitmapDescriptor.defaultMarker).then((value) {
    //   print("vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv111222");
    // },);

    socketConnect();

    // Refresh ride data when screen opens so the UI always reflects the latest
    // server state (status, ETA, driver info) without waiting for a socket event.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshRide());

    // Seed _socketStatus from API model so the banner shows the correct state
    // immediately when the screen opens (before any socket event arrives).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final detail = vihicalDriverDetailApiController
          .vihicalDriverDetailModel?.acceptedDDetail;
      if (detail == null) return;

      // Seed totalkm from driver detail API if not already set by calculate flow
      if (totalkm == 0) {
        final km = double.tryParse(detail.totKm?.toString() ?? '') ?? 0;
        if (km > 0) totalkm = km;
      }

      final apiStatus = detail.status ?? "";
      if (_socketStatus.isEmpty && apiStatus.isNotEmpty) {
        if (apiStatus == "5" || apiStatus == "6" || apiStatus == "3") {
          // Ride already started
          setState(() {
            if (_socketStatus != "3")
              _liveDistanceKm = 0; // reset stale pickup distance
            _socketStatus = "3";
            timervarable = true;
          });
        } else if (apiStatus == "2") {
          // Always use server values — stale globals from a previous ride must not bleed in.
          final apiExtratime = detail.totMinute?.toString() ?? "1";
          if (apiExtratime.isNotEmpty) extratime = apiExtratime;
          // Use double.tryParse — the API serializes tot_minute as a number
        // ('5' or '5.0'), and int.tryParse('5.0') returns null and we'd fall
        // back to 1 (60 s instead of 300 s).
        freeWaitSeconds = ((double.tryParse(extratime) ?? 1) * 60).round();
          if (detail.driverWaitPrice != null) {
            driverWaitPricePerMin = detail.driverWaitPrice!.toDouble();
          }
          // Always sync arrivedAtUtc from the server timestamp.
          if (detail.arrivedAtUtc != null) {
            arrivedAtUtc = DateTime.fromMillisecondsSinceEpoch(
                detail.arrivedAtUtc! * 1000,
                isUtc: true);
          } else {
            arrivedAtUtc ??= DateTime.now().toUtc();
          }
          // Discard saved wait-timer if it belongs to a different ride.
          if (waitTimerRequestId.isNotEmpty &&
              waitTimerRequestId != request_id) {
            waitTimerRemainingSeconds = -1;
            waitTimerRequestId = "";
            extraststus = "";
          }
          setState(() => _socketStatus = "2");
          _snapSheetToArrived();
        }
        // status "1" = driver on the way — no override needed (default banner)
      }
    });

    otpstatus = false;
    print("000000000000:-- ${widget.lat}");
    print("000000000000:-- ${widget.long}");
    print("000000livelat000000:-- ${livelat}");
    print("00000072.8753000000:-- ${livelong}");
    print("wwwwww:-- ${tot_secound}");

    // vihicalDriverDetailApiController.vihicaldriverdetailapi(driver_list: vihicalCalculateController.vihicalCalculateModel!.driverId!,uid: userid.toString(), d_id: widget.d_id, request_id: request_id).then((value) {
    //
    //   print("/////////value///:-- $value");
    //
    //   if(value["Result"] == true){
    //     tot_hour = value["accepted_d_detail"]["tot_hour"].toString();
    //     tot_time = value["accepted_d_detail"]["tot_minute"].toString();
    //     timeincressstatus = value["accepted_d_detail"]["status"].toString();
    //     print("-----timeincressstatus---:-- $timeincressstatus");
    //
    //     socket.emit('AcceRemoveOther',{
    //       'requestid': addVihicalCalculateController.addVihicalCalculateModel!.id,
    //       'driverid' : value["driverlist"],
    //     });
    //     // Get.back();
    //
    //     drivername = "${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.firstName} ${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.lastName}";
    //     drivervihicalnumber = "${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.vehicleNumber}";
    //     driverlanguage = "${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.language}";
    //     driverrating = "${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.rating}";
    //     driverimage = "${Config.imageurl}${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.profileImage}";
    //
    //     // Get.bottomSheet(
    //     //     isDismissible: false,
    //     //     isScrollControlled: true,
    //     //     enableDrag: false,
    //     //     StatefulBuilder(builder: (context, setState) {
    //     //       return Stack(
    //     //         clipBehavior: Clip.none,
    //     //         children: [
    //     //           GetBuilder<VihicalDriverDetailApiController>(builder: (vihicalDriverDetailApiController) {
    //     //             return Container(
    //     //               height: Get.height,
    //     //               width: Get.width,
    //     //               decoration: const BoxDecoration(
    //     //                 color: Colors.white,
    //     //                 borderRadius: BorderRadius.only(topLeft: Radius.circular(15),topRight: Radius.circular(15)),
    //     //               ),
    //     //               child: Stack(
    //     //                 children: [
    //     //                   GoogleMap(
    //     //                     initialCameraPosition: CameraPosition(target: LatLng(lat, long),zoom: 15),
    //     //                     myLocationEnabled: true,
    //     //                     tiltGesturesEnabled: true,
    //     //                     compassEnabled: true,
    //     //                     scrollGesturesEnabled: true,
    //     //                     zoomGesturesEnabled: true,
    //     //                     onMapCreated: _onMapCreated,
    //     //                     markers: Set<Marker>.of(markers.values),
    //     //                     polylines: Set<Polyline>.of(polylines.values),
    //     //                   ),
    //     //                   // mapwidget(),
    //     //                   Positioned(
    //     //                     bottom: 0,
    //     //                     child: Container(
    //     //                       height: 360,
    //     //                       width: Get.width,
    //     //                       decoration: const BoxDecoration(
    //     //                         color: Colors.white,
    //     //                         borderRadius: BorderRadius.only(topLeft: Radius.circular(15),topRight: Radius.circular(15)),
    //     //                       ),
    //     //                       child: Padding(
    //     //                         padding: const EdgeInsets.only(left: 15,right: 15),
    //     //                         child: Column(
    //     //                           mainAxisAlignment: MainAxisAlignment.start,
    //     //                           crossAxisAlignment: CrossAxisAlignment.center,
    //     //                           children: [
    //     //                             const SizedBox(height: 10,),
    //     //                             Row(
    //     //                               crossAxisAlignment: CrossAxisAlignment.center,
    //     //                               mainAxisAlignment: MainAxisAlignment.center,
    //     //                               children: [
    //     //                                 Container(
    //     //                                   height: 5,
    //     //                                   width: 50,
    //     //                                   decoration: BoxDecoration(
    //     //                                     color: Colors.grey.withOpacity(0.4),
    //     //                                     borderRadius: BorderRadius.circular(10),
    //     //                                   ),
    //     //                                 ),
    //     //                               ],
    //     //                             ),
    //     //                             const SizedBox(height: 10,),
    //     //                             Row(
    //     //                               children: [
    //     //
    //     //                                 if(vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.status == "1")
    //     //                                   const Text("Captain on the way",style: TextStyle(fontFamily: AppFonts.fontFamily, letterSpacing: -0.55, height: 1.02,color: Colors.black,fontSize: 18),)
    //     //                                 else if(vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.status == "2")
    //     //                                   Column(
    //     //                                     crossAxisAlignment: CrossAxisAlignment.start,
    //     //                                     children: [
    //     //                                       const Text("Captain has arrived",style: TextStyle(fontFamily: AppFonts.fontFamily, letterSpacing: -0.55, height: 1.02,color: Colors.black,fontSize: 18),),
    //     //                                       extraststus == "" ?
    //     //                                       Text("Free wait time of $tot_time mins has started.",style: const TextStyle(fontFamily: AppFonts.fontFamily, letterSpacing: -0.55, height: 1.02,color: Colors.black,fontSize: 12),):
    //     //                                       Text(extraststus,style: const TextStyle(fontFamily: AppFonts.fontFamily, letterSpacing: -0.55, height: 1.02,color: Colors.black,fontSize: 12),),
    //     //
    //     //
    //     //                                       // isloading22  ?
    //     //                                       // Text(extraststus,style: const TextStyle(fontFamily: AppFonts.fontFamily, letterSpacing: -0.55, height: 1.02,color: Colors.black,fontSize: 12),)
    //     //                                       //     :
    //     //                                       // Text("Free wait time of $tot_time mins has started.",style: const TextStyle(fontFamily: AppFonts.fontFamily, letterSpacing: -0.55, height: 1.02,color: Colors.black,fontSize: 12),)
    //     //
    //     //                                     ],
    //     //                                   )
    //     //                                 else if(vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.status == "3")
    //     //                                     const Text("Heading to the destination",style: TextStyle(fontFamily: AppFonts.fontFamily, letterSpacing: -0.55, height: 1.02,color: Colors.black,fontSize: 18),),
    //     //
    //     //
    //     //
    //     //                                 // switch (r) {
    //     //                                 // case 0:
    //     //                                 // // do something
    //     //                                 // break;
    //     //                                 // case myPI:
    //     //                                 // // do something else
    //     //                                 // break;
    //     //                                 // }
    //     //
    //     //                                 const Spacer(),
    //     //                                 // Container(
    //     //                                 //   height: 40,
    //     //                                 //   width: 80,
    //     //                                 //   decoration: BoxDecoration(
    //     //                                 //       color: theamcolore,
    //     //                                 //       borderRadius: BorderRadius.circular(30),
    //     //                                 //   ),
    //     //                                 //   child: Center(child: Text("${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.pickupTime}",style: const TextStyle(fontFamily: AppFonts.fontFamily, letterSpacing: -0.55, height: 1.02,color: Colors.white),),),
    //     //                                 // ),
    //     //                                 TimerScreen(hours: int.parse(tot_hour),minutes: int.parse(tot_time)-1),
    //     //                               ],
    //     //                             ),
    //     //                             const Divider(color: Colors.black,),
    //     //                             Row(
    //     //                               children: [
    //     //                                 const Text("Start your order with PIN"),
    //     //                                 // Text("${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.otp}"),
    //     //                                 const Spacer(),
    //     //
    //     //                                 for(int i=0; i<4; i++)
    //     //                                   Padding(
    //     //                                     padding: const EdgeInsets.only(left: 4.0),
    //     //                                     child: Container(
    //     //                                       height: 35,
    //     //                                       width: 30,
    //     //                                       decoration: BoxDecoration(
    //     //                                         border: Border.all(color: Colors.grey),
    //     //                                         borderRadius: BorderRadius.circular(10),
    //     //                                       ),
    //     //                                       child: Center(child: Text(vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.otp![i]),),
    //     //                                     ),
    //     //                                   )
    //     //
    //     //                               ],
    //     //                             ),
    //     //                             const SizedBox(height: 10,),
    //     //                             Container(
    //     //                               decoration: BoxDecoration(
    //     //                                   color: greaycolore,
    //     //                                   borderRadius: BorderRadius.circular(10)
    //     //                               ),
    //     //                               child: Padding(
    //     //                                 padding: const EdgeInsets.all(8.0),
    //     //                                 child: Column(
    //     //                                   children: [
    //     //                                     ListTile(
    //     //                                       isThreeLine: true,
    //     //                                       contentPadding: EdgeInsets.zero,
    //     //                                       title: Column(
    //     //                                         crossAxisAlignment: CrossAxisAlignment.start,
    //     //                                         children: [
    //     //                                           Text("${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.vehicleNumber}",style: const TextStyle(fontFamily: AppFonts.fontFamily, letterSpacing: -0.55, height: 1.02,fontSize: 18,color: Colors.black),),
    //     //                                           const SizedBox(height: 5,),
    //     //                                           Text("${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.carName}",style: const TextStyle(fontFamily: AppFonts.fontFamily, letterSpacing: -0.55, height: 1.02,fontSize: 15,color: Colors.grey)),
    //     //                                           const SizedBox(height: 8,),
    //     //                                         ],
    //     //                                       ),
    //     //                                       subtitle: Text("${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.firstName} ${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.lastName}",style: const TextStyle(fontFamily: AppFonts.fontFamily, letterSpacing: -0.55, height: 1.02,fontSize: 15,color: Colors.grey)),
    //     //                                       trailing: Stack(
    //     //                                         clipBehavior: Clip.none,
    //     //                                         children: [
    //     //                                           Container(
    //     //                                             height: 60,
    //     //                                             width: 60,
    //     //                                             decoration: BoxDecoration(
    //     //                                                 shape: BoxShape.circle,
    //     //                                                 image: DecorationImage(image: NetworkImage("${Config.imageurl}${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.profileImage}"),fit: BoxFit.cover)
    //     //                                             ),
    //     //                                             // child: Image(image: NetworkImage("https://i.pinimg.com/originals/a3/fc/98/a3fc98cd46931905114589e2e8abdc49.jpg"))
    //     //                                           ),
    //     //                                           Positioned(
    //     //                                             bottom: -15,
    //     //                                             left: 0,
    //     //                                             right: 0,
    //     //                                             child: Container(
    //     //                                               height: 25,
    //     //                                               width: 40,
    //     //                                               decoration: BoxDecoration(
    //     //                                                   color: Colors.white,
    //     //                                                   border: Border.all(color: Colors.grey.withOpacity(0.2)),
    //     //                                                   borderRadius: BorderRadius.circular(15)
    //     //                                               ),
    //     //                                               child: Center(child: Row(
    //     //                                                 crossAxisAlignment: CrossAxisAlignment.center,
    //     //                                                 mainAxisAlignment: MainAxisAlignment.center,
    //     //                                                 children: [
    //     //                                                   Text("${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.rating}"),
    //     //                                                   const SizedBox(width: 5,),
    //     //                                                   const Icon(Icons.star,color: Colors.yellow,size: 15,)
    //     //                                                 ],
    //     //                                               ),),
    //     //                                             ),
    //     //                                           )
    //     //                                         ],
    //     //                                       ),
    //     //                                     ),
    //     //                                     const SizedBox(height: 20,),
    //     //                                     Row(
    //     //                                       children: [
    //     //                                         Container(
    //     //                                           height: 45,
    //     //                                           width: 45,
    //     //                                           decoration: BoxDecoration(
    //     //                                               shape: BoxShape.circle,
    //     //                                               border: Border.all(color: Colors.grey)
    //     //                                           ),
    //     //                                           child: const Center(child: Icon(Icons.call,color: Colors.grey,size: 20,),),
    //     //                                         ),
    //     //                                         const SizedBox(width: 10,),
    //     //                                         Expanded(
    //     //                                           child: Container(
    //     //                                             height: 45,
    //     //                                             decoration: BoxDecoration(
    //     //                                                 borderRadius: BorderRadius.circular(30),
    //     //                                                 border: Border.all(
    //     //                                                   color: Colors.grey,
    //     //                                                 )
    //     //                                             ),
    //     //                                             child: Row(
    //     //                                               crossAxisAlignment: CrossAxisAlignment.center,
    //     //                                               children: [
    //     //                                                 const SizedBox(width: 10,),
    //     //                                                 const Icon(Icons.message,color: Colors.grey,size: 20,),
    //     //                                                 const SizedBox(width: 10,),
    //     //                                                 Text("Message ${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.firstName} ${vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.lastName}")
    //     //                                               ],
    //     //                                             ),
    //     //                                           ),
    //     //                                         )
    //     //                                       ],
    //     //                                     ),
    //     //                                     const SizedBox(height: 10,),
    //     //
    //     //                                   ],
    //     //                                 ),
    //     //                               ),
    //     //                             ),
    //     //                             const SizedBox(height: 10,),
    //     //                             ListTile(
    //     //                               contentPadding: EdgeInsets.zero,
    //     //                               title: const Text("Pickup From"),
    //     //                               // subtitle: Text("31"),
    //     //                               trailing: InkWell(
    //     //                                 onTap: () {
    //     //                                   commonbottomsheetcancelflow(context: context);
    //     //                                   // commonbottomsheetrequestsend(context: context);
    //     //                                 },
    //     //                                 child: Container(
    //     //                                   height: 40,
    //     //                                   width: 100,
    //     //                                   decoration: BoxDecoration(
    //     //                                     border: Border.all(color: Colors.grey.withOpacity(0.4)),
    //     //                                     borderRadius: BorderRadius.circular(30),
    //     //                                   ),
    //     //                                   child: const Center(child: Text("Trip Details"),),
    //     //                                 ),
    //     //                               ),
    //     //                             )
    //     //                           ],
    //     //                         ),
    //     //                       ),
    //     //                     ),
    //     //                   ),
    //     //
    //     //                 ],
    //     //               ),
    //     //             );
    //     //           },),
    //     //         ],
    //     //       );
    //     //     },)
    //     // );
    //   }
    // });
  }

  /// Ensures the socket is connected and joined to the customer room.
  /// Retries every second for up to 10 seconds in case the socket is mid-reconnect.
  void _ensureSocketJoined() {
    if (socket.connected) {
      socket.emit("join_customer_room", {"customer_id": useridgloable});
      debugPrint('[socket] join_customer_room emitted (already connected)');
      return;
    }
    socket.connect();
    int attempts = 0;
    Timer.periodic(const Duration(seconds: 1), (timer) {
      attempts++;
      if (socket.connected) {
        socket.emit("join_customer_room", {"customer_id": useridgloable});
        debugPrint('[socket] join_customer_room emitted after $attempts s');
        timer.cancel();
      } else if (attempts >= 10) {
        debugPrint('[socket] gave up waiting for connection after 10s');
        timer.cancel();
      }
    });
  }

  void _snapSheetToArrived() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        if (_sheetController.isAttached && _sheetController.size < 0.34) {
          _sheetController.animateTo(
            0.34,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
          );
        }
      } catch (_) {}
    });
  }

  void _setSocketStatus(String status) {
    if (!mounted) return;
    setState(() => _socketStatus = status);
    _slideController.forward(from: 0);
    if (status == "2") _snapSheetToArrived();
  }

  // ── Customer live-location sharing ──────────────────────────────────────────
  // Started as soon as DriverDetailScreen connects (i.e., from acceptance —
  // status 1 — onward). Opens a GPS stream and emits the customer's position
  // every 4 s via the C_CustomerLocation socket event so the driver app can
  // (a) update the pickup marker as the customer walks, and (b) draw the
  // existing "find me" dashed line once the driver arrives. Stops at status 3
  // (Picked Up) — see _stopCustomerLocationSharing call in the ride-started
  // socket handler.
  //
  // The actual GPS subscription and socket emit live in a separate
  // foreground-service ISOLATE (see lib/services/customer_location_service.dart).
  // That isolate survives foreground, background, AND swipe-away/terminated
  // states — which an in-screen Geolocator subscription cannot, because
  // the OS kills the UI isolate when the app is swiped from recents.
  // We just hand the service the driver/request IDs and the socket URL,
  // and stop it once OTP verifies.
  void _startCustomerLocationSharing() {
    debugPrint('🟡 [LiveCustomer/Customer] startCustomerLocationSharing called '
        '(driver_id=$driver_id, request_id=$request_id, c_id=$useridgloable)');
    CustomerLocationService.start(
      driverId: driver_id.toString(),
      requestId: request_id.toString(),
      customerId: useridgloable.toString(),
      socketUrl: Config.imageurl,
    );
  }

  void _stopCustomerLocationSharing() {
    debugPrint('🟡 [LiveCustomer/Customer] stopCustomerLocationSharing called');
    CustomerLocationService.stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint('🟠 [CancelRetry] DriverDetailScreen RESUMED — kicking immediate _refreshRide');
      // Do NOT dispose the GoogleMapController here. On iOS the underlying
      // platform view survives backgrounding — disposing the controller
      // while the GoogleMap widget is still mounted causes the
      // "recreating_view, trying to create an already created view, view
      // id: '0'" PlatformException when Flutter tries to rebuild it.
      // The native map handles resume correctly on its own; we just need
      // to re-apply style and force a frame.
      if (_mapController != null && _is3DMode) {
        try {
          _mapController!.setMapStyle(themeForMap);
        } catch (_) {}
      }
      if (mounted) setState(() {});
      // Reconnect socket if it dropped while backgrounded
      if (!socket.connected) {
        socketConnect(force: true);
      }
      // Immediately check if the ride was cancelled while we were backgrounded
      // — the offline-cancel path that the Vehicle_Accept_Cancel socket can't
      // cover. _refreshRide reads /vehicle_driver_detail and short-circuits to
      // navigateAfterDriverCancel() if status='4'/'9'. Keeping it un-delayed so
      // the user doesn't briefly see the stale map.
      if (mounted) _refreshRide();
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (!mounted) return;
        _drawRoute();
        _fitBoundsToShowPickupAndDrop();
      });
    }
  }

  @override
  void dispose() {
    _DriverDetailScreenState.openChatSheet = null;
    driverDetailOpenChatSheet = null;
    WidgetsBinding.instance.removeObserver(this);
    // Remove all socket listeners registered by this screen
    socket.off('Ride_Complete_Notify');
    socket.off('V_Driver_Location$useridgloable');
    socket.off('Vehicle_D_IAmHere');
    socket.off('Vehicle_Accept_Cancel$useridgloable');
    socket.off('ride_cancelled');
    socket.off('Vehicle_Ride_Start_End$useridgloable');
    socket.off('Vehicle_Ride_OTP');
    socket.off('Vehicle_Ride_Payment$useridgloable');
    socket.off('New_Chat$useridgloable');
    // Reset the registration flag so if the customer re-enters
    // DriverDetailScreen (e.g. push + pop + push during the same ride) the
    // chat listener is re-attached. Without this reset, the guard in
    // socketConnect silently skips registration on the second mount and
    // the chat auto-open breaks.
    _chatListenerRegistered = false;
    // NOTE: Do NOT stop the background location service here. The service
    // is the whole point of surviving screen-dispose / swipe-away — it
    // must keep streaming GPS to the driver until OTP-verify (handled by
    // the Vehicle_Ride_Start_End socket listener) or ride-cancel.
    _routeRefreshTimer?.cancel();
    _mapController?.dispose();
    _pulseController.dispose();
    _slideController.dispose();
    _rippleController.dispose();
    _markerAnimController?.removeListener(_onMarkerAnimTick);
    _markerAnimController?.dispose();
    _arrivedBannerVersion.dispose();
    _sheetVersion.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  Future<void> _openDirectionsInMaps() async {
    // Build destination — prefer coords, fall back to place name text
    final String destCoords;
    final String destQuery;
    if (latitudedrop != 0 && longitudedrop != 0) {
      destCoords = '$latitudedrop,$longitudedrop';
      destQuery = destCoords;
    } else {
      final dropName = droptitle.isNotEmpty
          ? droptitle
          : (dropsubtitle.isNotEmpty ? dropsubtitle : dropcontroller.text);
      if (dropName.isEmpty) {
        showAppToast("Destination not available");
        return;
      }
      destCoords = '';
      destQuery = Uri.encodeComponent(dropName);
    }

    // Try native Google Maps navigation URI (auto-starts turn-by-turn driving)
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // comgooglemaps:// launches Google Maps in navigation mode on iOS
      final gmapsUri = Uri.parse(
          'comgooglemaps://?daddr=${destCoords.isNotEmpty ? destCoords : destQuery}'
          '&directionsmode=driving');
      if (await canLaunchUrl(gmapsUri)) {
        await launchUrl(gmapsUri, mode: LaunchMode.externalApplication);
        return;
      }
      // Fallback: Apple Maps with navigation
      final appleMapsUri = Uri.parse(
          'maps://?daddr=${destCoords.isNotEmpty ? destCoords : destQuery}'
          '&dirflg=d');
      if (await canLaunchUrl(appleMapsUri)) {
        await launchUrl(appleMapsUri, mode: LaunchMode.externalApplication);
        return;
      }
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      // google.navigation: URI auto-starts turn-by-turn navigation on Android
      final navUri = destCoords.isNotEmpty
          ? Uri.parse('google.navigation:q=$destCoords&mode=d')
          : Uri.parse('google.navigation:q=$destQuery&mode=d');
      if (await canLaunchUrl(navUri)) {
        await launchUrl(navUri, mode: LaunchMode.externalApplication);
        return;
      }
    }

    // Universal fallback — opens Google Maps directions in browser / app
    final webUrl = Uri.parse('https://www.google.com/maps/dir/?api=1'
        '&destination=$destQuery'
        '&travelmode=driving');
    if (await canLaunchUrl(webUrl)) {
      await launchUrl(webUrl, mode: LaunchMode.externalApplication);
    } else {
      showAppToast("Could not open maps");
    }
  }

  Future<void> _openTrackDriverInMaps() async {
    double lat = 0, lng = 0;
    if (livelat != 0 && livelong != 0) {
      lat = livelat;
      lng = livelong;
    } else {
      final detail = vihicalDriverDetailApiController
          .vihicalDriverDetailModel?.acceptedDDetail;
      if (detail?.latitude != null &&
          detail?.longitude != null &&
          detail!.latitude!.isNotEmpty &&
          detail.longitude!.isNotEmpty) {
        lat = double.tryParse(detail.latitude!) ?? 0;
        lng = double.tryParse(detail.longitude!) ?? 0;
      }
    }
    if (lat == 0 || lng == 0) {
      showAppToast("Driver location not available yet");
      return;
    }
    final url = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      showAppToast("Could not open maps");
    }
  }

  Future<void> _makingPhoneCall({required String number}) async {
    // Try launching the call directly first
    final url = Uri.parse('tel:$number');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
        return;
      }
    } catch (_) {}

    // Call failed — show bottom sheet with driver details
    if (!mounted) return;
    _showDriverContactSheet(number);
  }

  void _showDriverContactSheet(String number) {
    final detail = vihicalDriverDetailApiController
        .vihicalDriverDetailModel?.acceptedDDetail;
    final driverName =
        '${detail?.firstName ?? ''} ${detail?.lastName ?? ''}'.trim();
    final vehicleNumber = detail?.vehicleNumber ?? '';
    final profileImage = detail?.profileImage ?? '';

    Get.bottomSheet(
      isScrollControlled: true,
      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 20),

                // Driver avatar
                ClipOval(
                  child: profileImage.isNotEmpty
                      ? Image.network(
                          profileImage,
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 64,
                            height: 64,
                            color: Colors.grey.shade200,
                            child: Icon(Icons.person,
                                size: 32, color: Colors.grey.shade400),
                          ),
                        )
                      : Container(
                          width: 64,
                          height: 64,
                          color: Colors.grey.shade200,
                          child: Icon(Icons.person,
                              size: 32, color: Colors.grey.shade400),
                        ),
                ),
                const SizedBox(height: 14),

                // Driver name
                if (driverName.isNotEmpty)
                  Text(
                    driverName,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1A1A1A),
                      letterSpacing: -0.3,
                    ),
                  ),

                if (vehicleNumber.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    vehicleNumber,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // Phone number with copy
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.phone_rounded,
                          size: 20, color: Colors.grey.shade600),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SelectableText(
                          number,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1A1A1A),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: number));
                          showAppToast("Phone number copied");
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFFF6C945).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.copy_rounded,
                              size: 18, color: Color(0xFFE7BA34)),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Try call again button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      Get.back();
                      final url = Uri.parse('tel:$number');
                      try {
                        await launchUrl(url);
                      } catch (_) {
                        showAppToast(
                            "Unable to make call. Please dial manually.");
                      }
                    },
                    icon: const Icon(Icons.call_rounded, size: 20),
                    label: Text(
                      "Try Calling Again",
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A1A1A),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 60),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ColorNotifier notifier = ColorNotifier();

  // ── STATE 1: Driver on the way ──────────────────────────────────────────────
  Widget _buildOnTheWayBanner() {
    final detail = vihicalDriverDetailApiController
        .vihicalDriverDetailModel?.acceptedDDetail;
    final driverName =
        '${detail?.firstName ?? ''} ${detail?.lastName ?? ''}'.trim();
    final otp = detail?.otp ?? '';
    final digits = otp.characters.toList();

    const accent = Color(0xFF3B82F6);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: notifier.isDark ? const Color(0xFF111827) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: notifier.isDark
              ? accent.withValues(alpha: 0.22)
              : accent.withValues(alpha: 0.15),
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.directions_car_rounded,
                      color: accent, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "On the way",
                        style: const TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: accent,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        driverName.isNotEmpty
                            ? "$driverName is coming to pick you up"
                            : "Driver is on the way to pick you up",
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: notifier.textColor,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: _refreshRide,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: notifier.isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : accent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: _isRefreshing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: accent),
                          )
                        : const Icon(Icons.refresh_rounded,
                            size: 16, color: accent),
                  ),
                ),
              ],
            ),
          ),
          if (digits.isNotEmpty) ...[
            Divider(
              height: 1,
              color: notifier.isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : accent.withValues(alpha: 0.1),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Row(
                children: [
                  Icon(Icons.shield_rounded,
                      size: 15,
                      color: notifier.isDark ? Colors.white38 : accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Share OTP with driver to start ride",
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color:
                            notifier.isDark ? Colors.white54 : Colors.grey[600],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: digits
                        .map((d) => Container(
                              width: 32,
                              height: 38,
                              margin: const EdgeInsets.only(left: 4),
                              decoration: BoxDecoration(
                                color: notifier.isDark
                                    ? const Color(0xFF1E293B)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.35),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.1),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  d,
                                  style: const TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1D4ED8),
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── STATE 2: Captain arrived ─────────────────────────────────────────────────
  Widget _buildArrivedBanner() {
    final detail = vihicalDriverDetailApiController
        .vihicalDriverDetailModel?.acceptedDDetail;
    final driverName =
        '${detail?.firstName ?? ''} ${detail?.lastName ?? ''}'.trim();
    final isExtra = extraststus.isNotEmpty;

    final accent = isExtra ? const Color(0xFFEF4444) : const Color(0xFF16A34A);
    final bgColor = notifier.isDark
        ? (isExtra ? const Color(0xFF1F1010) : const Color(0xFF0F1F14))
        : (isExtra ? const Color(0xFFFFF5F5) : const Color(0xFFF0FDF4));

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(
              children: [
                AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (_, __) => Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      isExtra
                          ? Icons.timer_off_rounded
                          : Icons.where_to_vote_rounded,
                      color: accent,
                      size: 19,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isExtra ? "Extra wait charges" : "Captain arrived",
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: accent,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        driverName.isNotEmpty
                            ? "$driverName is waiting for you"
                            : "Your captain has arrived",
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: notifier.textColor,
                          letterSpacing: -0.2,
                        ),
                      ),
                      if (extratime.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          isExtra
                              ? "Extra charges are being applied"
                              : "Free wait: $extratime min",
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: accent.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (extratime.isNotEmpty) ...[
                  TimerScreen(
                    key: _timerKey,
                    hours: 0,
                    minutes: (double.tryParse(extratime) ?? 0).round(),
                    secound: (double.tryParse(tot_secound) ?? 0).round(),
                    bookingType: "taxi",
                    textColor: accent,
                    onTimeUp: () => _arrivedBannerVersion.value++,
                  ),
                  const SizedBox(width: 8),
                ],
                GestureDetector(
                  onTap: _refreshRide,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: _isRefreshing
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: accent),
                          )
                        : Icon(Icons.refresh_rounded, size: 16, color: accent),
                  ),
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: notifier.isDark
                ? Colors.white.withValues(alpha: 0.06)
                : accent.withValues(alpha: 0.1),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(
              children: [
                Icon(Icons.shield_rounded,
                    size: 15, color: notifier.isDark ? Colors.white38 : accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Share OTP with driver to start ride",
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color:
                          notifier.isDark ? Colors.white54 : Colors.grey[600],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Builder(builder: (ctx) {
                  final otpVal = vihicalDriverDetailApiController
                          .vihicalDriverDetailModel?.acceptedDDetail?.otp ??
                      '';
                  final otpDigits = otpVal.characters.toList();
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: otpDigits
                        .map((d) => Container(
                              width: 32,
                              height: 38,
                              margin: const EdgeInsets.only(left: 4),
                              decoration: BoxDecoration(
                                color: notifier.isDark
                                    ? accent.withValues(alpha: 0.1)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.35),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.08),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  d,
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ))
                        .toList(),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── STATE 3: Heading to destination ─────────────────────────────────────────
  Widget _buildHeadingBanner() {
    final detail = vihicalDriverDetailApiController
        .vihicalDriverDetailModel?.acceptedDDetail;
    final driverName =
        '${detail?.firstName ?? ''} ${detail?.lastName ?? ''}'.trim();

    final accentText = notifier.isDark ? theamcolor : const Color(0xFF92400E);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color:
            notifier.isDark ? const Color(0xFF1A1700) : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theamcolor.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: theamcolor.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: theamcolor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(Icons.navigation_rounded, color: accentText, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Ride in progress",
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: accentText,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  driverName.isNotEmpty
                      ? "$driverName is heading to your destination"
                      : "Heading to your destination",
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: notifier.textColor,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: _refreshRide,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theamcolor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: _isRefreshing
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: accentText),
                    )
                  : Icon(Icons.refresh_rounded, size: 16, color: accentText),
            ),
          ),
        ],
      ),
    );
  }

  // Shared info chip used in banners
  Widget _buildInfoChip(IconData icon, String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build ride info rows
  Widget _buildRideInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                letterSpacing: -0.55,
                height: 1.02,
                fontSize: 14.sp,
                color: Colors.grey[600]),
          ),
        ),
        Text(
          value,
          style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              letterSpacing: -0.55,
              height: 1.02,
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: notifier.textColor),
        ),
      ],
    );
  }

  Widget _buildStatItem(
      IconData icon, String label, String value, ColorNotifier n) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: theamcolor),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            letterSpacing: -0.4,
            height: 1.1,
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            color: n.textColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            letterSpacing: -0.3,
            fontSize: 11.sp,
            color: Colors.grey[500],
          ),
        ),
      ],
    );
  }

  Widget _buildStatDivider() {
    return Container(
      width: 1,
      height: 36,
      color: Colors.grey.withOpacity(0.2),
    );
  }

  // Helper method for 2x2 grid ride info items
  Widget _buildRideInfoGridItem(IconData icon, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: Colors.grey[500]),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  letterSpacing: -0.55,
                  height: 1.02,
                  fontSize: 12.sp,
                  color: Colors.grey[500]),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 2),
          child: Text(
            value,
            style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                letterSpacing: -0.55,
                height: 1.02,
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: notifier.textColor),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    return PopScope(
      // Allow the normal pop so we return to the underlying BottomNavBarScreen
      // that was already in the navigation stack. Previously this used
      // pushAndRemoveUntil to create a fresh BottomNavBarScreen, which
      // re-ran its initState → _checkActiveRideOnLaunch → auto-pushed
      // DriverDetailScreen again, trapping the user on this page.
      canPop: true,
      onPopInvoked: (didPop) {
        if (didPop) {
          // Mark this ride as explicitly dismissed so any subsequent
          // BottomNavBarScreen rebuild (e.g. via Get.offAll elsewhere in the
          // app) doesn't auto-reopen DriverDetailScreen from its
          // _checkActiveRideOnLaunch → upcoming-list check.
          markDriverDetailScreenDismissedByUser(request_id.toString());
        }
      },
      child: Scaffold(
        body: GetBuilder<VihicalDriverDetailApiController>(
          builder: (vihicalDriverDetailApiController) {
            final detail = vihicalDriverDetailApiController
                .vihicalDriverDetailModel?.acceptedDDetail;
            if (detail == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final price = detail.price ?? 0.0;
            final tipPrice = detail.tipPrice ?? 0.0;
            final promo = detail.walletPromotion;
            final hasWalletPromo = promo != null && (promo.discount ?? 0) > 0;
            final walletDiscount =
                hasWalletPromo ? (promo.discount ?? 0).toDouble() : 0.0;
            // original_fare = customer_pays (before promo), discounted = original - discount
            final originalFare = hasWalletPromo
                ? (promo.originalFare ?? price).toDouble()
                : price.toDouble();
            final discountedFare = hasWalletPromo
                ? (originalFare - walletDiscount)
                : price.toDouble();

            return Stack(
              children: [
                // Pointer-level gesture detection. We can't reliably use
                // GoogleMap's onCameraMoveStarted to distinguish "user
                // panned" from "we just called moveCamera ourselves" —
                // the camera-follow loop calls moveCamera every animation
                // tick (~30–60 Hz), so any timestamp guard against
                // _lastMoveCameraMs always says "we just moved" and the
                // user pan is silently swallowed.
                //
                // Instead, watch raw pointer-down events at the widget
                // tree level. The GoogleMap doesn't absorb them, so any
                // touch on the map area lands here first. The moment a
                // finger touches the map we flip _userPanned = true,
                // which makes the auto-camera early-return in the
                // animation tick. The Recenter button (always visible
                // bottom-right) clears the flag and resumes auto-follow.
                Listener(
                  onPointerDown: (_) {
                    if (!_userPanned) {
                      setState(() {
                        _userPanned = true;
                      });
                    }
                  },
                  child: GoogleMap(
                    // Stable key prevents the platform view from being
                    // destroyed and recreated on every GetBuilder rebuild,
                    // which causes the iOS "recreating_view" crash.
                    key: const ValueKey('driver_detail_map'),
                    padding: EdgeInsets.only(
                        bottom: Get.height * 0.25, top: Get.height * 0.08),
                    initialCameraPosition: CameraPosition(
                        target: LatLng(widget.lat, widget.long), zoom: 14),
                    myLocationEnabled: false,
                    tiltGesturesEnabled: false,
                    compassEnabled: false,
                    trafficEnabled: false,
                    buildingsEnabled: false,
                    myLocationButtonEnabled: false,
                    onMapCreated: (controller) {
                      // Style only applied in 3D mode; 2D uses default look
                      if (_is3DMode && themeForMap.isNotEmpty) {
                        try {
                          controller.setMapStyle(themeForMap);
                        } catch (_) {}
                      }
                      _onMapCreated(controller);
                    },
                    markers: Set<Marker>.of(markers.values),
                    polylines: Set<Polyline>.of(polylines.values),
                    circles: _proximityCircles,
                  ),
                ),
                // ── Nav HUD banner — top of map ──────────────────────
                if (_navManeuver.isNotEmpty)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 8,
                    left: 16,
                    right: 110,
                    child: _DDNavBanner(
                      maneuver: _navManeuver,
                      instruction: _navInstruction,
                      distanceM: _navDistanceM,
                    ),
                  ),
                // ── Back button — floats above bottom sheet top-left ──
                Positioned(
                  left: 16,
                  bottom: Get.height * _sheetSize + 12,
                  child: GestureDetector(
                    onTap: () {
                      Navigator.of(context, rootNavigator: true)
                          .pushAndRemoveUntil(
                        MaterialPageRoute(
                            builder: (_) =>
                                BottomNavBarScreen(selectvihical: false)),
                        (route) => false,
                      );
                    },
                    child: Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.92),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.18),
                            blurRadius: 14,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Center(
                          child: Image(
                        image: AssetImage("assets/arrow-left.png"),
                        height: 22,
                      )),
                    ),
                  ),
                ),
                // SOS button — top right, calls Pool Pal support
                Positioned(
                  top: 60,
                  right: 15,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      final url = Uri.parse('tel:${Config.sosSupportNumber}');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url);
                      }
                    },
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF3B30),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF3B30).withOpacity(0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.sos_rounded,
                              color: Colors.white, size: 20),
                          SizedBox(width: 5),
                          Text(
                            'SOS',
                            style: TextStyle(
                              fontFamily: 'GoogleSans',
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // ── MAP CONTROL BUTTONS — side by side above sheet ────
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: Get.height * _sheetSize + 10,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Recenter — only visible when user has panned
                      if (_userPanned) ...[
                        _MapIconButton(
                          icon: Icons.my_location,
                          label: 'Recenter',
                          color: const Color(0xFF276EF1),
                          onTap: _recenterCamera,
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
                        color:
                            _is3DMode ? Colors.orange : const Color(0xFF276EF1),
                        onTap: () {
                          if (_is3DMode) {
                            _exitNavView();
                          } else {
                            _enterNavView();
                          }
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                ),
                // ── DRAGGABLE BOTTOM SHEET ─────────────────────────────
                DraggableScrollableSheet(
                  controller: _sheetController,
                  expand: true,
                  initialChildSize: 0.22,
                  minChildSize: 0.22,
                  maxChildSize: 0.88,
                  snap: true,
                  snapSizes: const [0.22, 0.34, 0.60, 0.88],
                  builder: (sheetCtx, scrollController) {
                    return ValueListenableBuilder<int>(
                      valueListenable: _sheetVersion,
                      builder: (_, __, ___) {
                        // ── local aliases ──────────────────────────────────────
                        final detail = vihicalDriverDetailApiController
                            .vihicalDriverDetailModel?.acceptedDDetail;
                        final driverName =
                            '${detail?.firstName ?? ''} ${detail?.lastName ?? ''}'
                                .trim();
                        final driverImage = detail?.profileImage ?? '';
                        final driverRating = (detail?.rating ?? 0.0).toDouble();
                        final driverTrips = detail?.totCompleteOrder ?? 0;
                        final vehicleName = detail?.carName ?? '';
                        final vehiclePlate = detail?.vehicleNumber ?? '';
                        final otp = detail?.otp ?? '';
                        final tipVal =
                            (double.tryParse(tipPrice.toString()) ?? 0);
                        final totalFare = discountedFare + tipVal;
                        // Distance to display: prefer live socket text, then
                        // socket km, then compute Haversine on the spot from
                        // last-known driver coords (livelat/livelong) so the
                        // tile keeps showing a value even after the driver
                        // arrived and stopped sending location updates.
                        // Matches the driver app's local fallback approach.
                        String distanceText;
                        if (_liveDistanceText.isNotEmpty) {
                          distanceText = _liveDistanceText;
                        } else {
                          double kmForDisplay = _liveDistanceKm;
                          if (kmForDisplay <= 0 &&
                              livelat != 0 && livelong != 0) {
                            kmForDisplay = _haversineKm(
                                livelat, livelong, widget.lat, widget.long);
                          }
                          if (kmForDisplay > 0) {
                            distanceText = kmForDisplay < 1.0
                                ? '${(kmForDisplay * 1000).round()} m'
                                : '${kmForDisplay.toStringAsFixed(1)} km';
                          } else {
                            distanceText = '—';
                          }
                        }
                        final dStatus = _socketStatus.isNotEmpty
                            ? _socketStatus
                            : (detail?.status ?? '1');
                        final isArrived = dStatus == '2' &&
                            !(otpstatus == true || dStatus == '3');
                        final isInProgress =
                            otpstatus == true || dStatus == '3';
                        final isNearby =
                            _nearbyHapticFired && !isArrived && !isInProgress;

                        // ── status pill config ─────────────────────────────────
                        final Color statusColor = isInProgress
                            ? const Color(0xff276EF1) // blue — ride active
                            : isArrived
                                ? const Color(0xff16A34A) // green — arrived
                                : isNearby
                                    ? const Color(
                                        0xff0EA5E9) // sky — almost there
                                    : const Color(
                                        0xff6366F1); // indigo — on the way
                        final String statusLabel = isInProgress
                            ? 'Ride in progress'
                            : isArrived
                                ? 'Driver arrived'
                                : isNearby
                                    ? 'Almost there!'
                                    : 'Driver on the way';
                        final IconData statusIcon = isInProgress
                            ? Icons.directions_car_rounded
                            : isArrived
                                ? Icons.where_to_vote_rounded
                                : isNearby
                                    ? Icons.near_me_rounded
                                    : Icons.navigation_rounded;

                        // ── wait timer visible only when arrived ──────────────
                        final bool showWaitTimer =
                            isArrived && extratime.isNotEmpty;

                        return Container(
                          decoration: BoxDecoration(
                            color: notifier.isDark
                                ? const Color(0xff1A1A1C)
                                : Colors.white,
                            borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(28),
                                topRight: Radius.circular(28)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.22),
                                blurRadius: 40,
                                offset: const Offset(0, -6),
                              ),
                              BoxShadow(
                                color:
                                    const Color(0xffE7C334).withOpacity(0.08),
                                blurRadius: 20,
                                offset: const Offset(0, -2),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Gold top accent bar
                              Container(
                                height: 3,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      Color(0xffE7C334),
                                      Colors.transparent,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(28),
                                    topRight: Radius.circular(28),
                                  ),
                                ),
                              ),
                              Flexible(
                                child: SingleChildScrollView(
                                  controller: scrollController,
                                  physics: const BouncingScrollPhysics(),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // ── drag handle ───────────────────────────────
                                      const SizedBox(height: 10),
                                      Center(
                                        child: Container(
                                          height: 4,
                                          width: 44,
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade300,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                      ),

                                      // ── 3. STATUS + DISTANCE + ETA STRIP ──────────
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: notifier.isDark
                                                ? const Color(0xff2C2C2E)
                                                : Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                                color: notifier.isDark
                                                    ? Colors.white
                                                        .withOpacity(0.07)
                                                    : Colors.grey.shade100),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(
                                                    notifier.isDark
                                                        ? 0.15
                                                        : 0.04),
                                                blurRadius: 10,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            children: [
                                              // ── Top row: Status | Distance | ETA ──
                                              IntrinsicHeight(
                                                child: Row(
                                                  children: [
                                                    // Status
                                                    Expanded(
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                vertical: 12,
                                                                horizontal: 8),
                                                        child: AnimatedSwitcher(
                                                          duration:
                                                              const Duration(
                                                                  milliseconds:
                                                                      380),
                                                          child: Column(
                                                            key: ValueKey(
                                                                statusLabel),
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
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
                                                              Text(
                                                                statusLabel,
                                                                textAlign:
                                                                    TextAlign
                                                                        .center,
                                                                style:
                                                                    TextStyle(
                                                                  fontFamily:
                                                                      AppFonts
                                                                          .fontFamily,
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  color:
                                                                      statusColor,
                                                                  letterSpacing:
                                                                      -0.1,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    // Divider
                                                    VerticalDivider(
                                                      width: 1,
                                                      thickness: 1,
                                                      color: notifier.isDark
                                                          ? Colors.white
                                                              .withOpacity(0.07)
                                                          : Colors
                                                              .grey.shade100,
                                                    ),
                                                    // Distance
                                                    Expanded(
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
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
                                                                color: notifier
                                                                        .isDark
                                                                    ? Colors
                                                                        .white54
                                                                    : Colors.grey[
                                                                        500]),
                                                            const SizedBox(
                                                                height: 6),
                                                            Text(
                                                              distanceText,
                                                              textAlign:
                                                                  TextAlign
                                                                      .center,
                                                              style: TextStyle(
                                                                fontFamily: AppFonts
                                                                    .fontFamily,
                                                                fontSize: 14,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w800,
                                                                color: notifier
                                                                    .textColor,
                                                                letterSpacing:
                                                                    -0.3,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                                height: 2),
                                                            Text(
                                                              'Distance',
                                                              style: TextStyle(
                                                                fontFamily: AppFonts
                                                                    .fontFamily,
                                                                fontSize: 11,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                                color: notifier
                                                                        .isDark
                                                                    ? Colors
                                                                        .white38
                                                                    : Colors.grey[
                                                                        500],
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                    // Divider
                                                    VerticalDivider(
                                                      width: 1,
                                                      thickness: 1,
                                                      color: notifier.isDark
                                                          ? Colors.white
                                                              .withOpacity(0.07)
                                                          : Colors
                                                              .grey.shade100,
                                                    ),
                                                    // ETA / Wait timer
                                                    Expanded(
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                vertical: 12,
                                                                horizontal: 8),
                                                        child: AnimatedSwitcher(
                                                          duration:
                                                              const Duration(
                                                                  milliseconds:
                                                                      300),
                                                          child: showWaitTimer
                                                              ? Column(
                                                                  key: const ValueKey(
                                                                      'wait'),
                                                                  mainAxisSize:
                                                                      MainAxisSize
                                                                          .min,
                                                                  children: [
                                                                    Icon(
                                                                      extraststus.isNotEmpty
                                                                          ? Icons
                                                                              .timer_off_rounded
                                                                          : Icons
                                                                              .timer_outlined,
                                                                      size: 18,
                                                                      color: extraststus
                                                                              .isNotEmpty
                                                                          ? const Color(
                                                                              0xFFEF4444)
                                                                          : const Color(
                                                                              0xffF97316),
                                                                    ),
                                                                    const SizedBox(
                                                                        height:
                                                                            6),
                                                                    TimerScreen(
                                                                      key:
                                                                          _timerKey,
                                                                      hours: 0,
                                                                      minutes:
                                                                          (double.tryParse(extratime) ?? 0)
                                                                              .round(),
                                                                      secound:
                                                                          (double.tryParse(tot_secound) ?? 0)
                                                                              .round(),
                                                                      bookingType:
                                                                          "taxi",
                                                                      textColor: extraststus
                                                                              .isNotEmpty
                                                                          ? const Color(
                                                                              0xFFEF4444)
                                                                          : const Color(
                                                                              0xffF97316),
                                                                      onTimeUp: () =>
                                                                          _arrivedBannerVersion
                                                                              .value++,
                                                                    ),
                                                                    const SizedBox(
                                                                        height:
                                                                            2),
                                                                    Text(
                                                                      extraststus
                                                                              .isNotEmpty
                                                                          ? 'Extra wait'
                                                                          : 'Wait time',
                                                                      style:
                                                                          TextStyle(
                                                                        fontFamily:
                                                                            AppFonts.fontFamily,
                                                                        fontSize:
                                                                            11,
                                                                        fontWeight:
                                                                            FontWeight.w500,
                                                                        color: extraststus.isNotEmpty
                                                                            ? const Color(0xFFEF4444)
                                                                            : const Color(0xffF97316),
                                                                      ),
                                                                    ),
                                                                    if (driverWaitPricePerMin >
                                                                        0)
                                                                      Padding(
                                                                        padding: const EdgeInsets
                                                                            .only(
                                                                            top: 2),
                                                                        child:
                                                                            Text(
                                                                          extraststus.isNotEmpty
                                                                              ? '₹${driverWaitPricePerMin.toStringAsFixed(driverWaitPricePerMin.truncateToDouble() == driverWaitPricePerMin ? 0 : 2)}/min'
                                                                              : 'Free ${(freeWaitSeconds / 60).round()} min · ₹${driverWaitPricePerMin.toStringAsFixed(driverWaitPricePerMin.truncateToDouble() == driverWaitPricePerMin ? 0 : 2)}/min after',
                                                                          textAlign:
                                                                              TextAlign.center,
                                                                          style:
                                                                              TextStyle(
                                                                            fontFamily:
                                                                                AppFonts.fontFamily,
                                                                            fontSize:
                                                                                12,
                                                                            fontWeight:
                                                                                FontWeight.w600,
                                                                            color: extraststus.isNotEmpty
                                                                                ? const Color(0xFFEF4444)
                                                                                : const Color(0xff6b7394),
                                                                          ),
                                                                        ),
                                                                      ),
                                                                  ],
                                                                )
                                                              : Column(
                                                                  key: const ValueKey(
                                                                      'eta'),
                                                                  mainAxisSize:
                                                                      MainAxisSize
                                                                          .min,
                                                                  children: [
                                                                    Icon(
                                                                        Icons
                                                                            .access_time_rounded,
                                                                        size:
                                                                            18,
                                                                        color: notifier.isDark
                                                                            ? Colors.white54
                                                                            : Colors.grey[500]),
                                                                    const SizedBox(
                                                                        height:
                                                                            6),
                                                                    Text(
                                                                      _liveEtaText
                                                                              .isNotEmpty
                                                                          ? _liveEtaText
                                                                          : (_liveEtaMin.isNotEmpty
                                                                              ? '$_liveEtaMin min'
                                                                              : '$tot_time min'),
                                                                      textAlign:
                                                                          TextAlign
                                                                              .center,
                                                                      style:
                                                                          TextStyle(
                                                                        fontFamily:
                                                                            AppFonts.fontFamily,
                                                                        fontSize:
                                                                            14,
                                                                        fontWeight:
                                                                            FontWeight.w800,
                                                                        color: notifier
                                                                            .textColor,
                                                                        letterSpacing:
                                                                            -0.3,
                                                                      ),
                                                                    ),
                                                                    const SizedBox(
                                                                        height:
                                                                            2),
                                                                    Text(
                                                                      'ETA',
                                                                      style:
                                                                          TextStyle(
                                                                        fontFamily:
                                                                            AppFonts.fontFamily,
                                                                        fontSize:
                                                                            11,
                                                                        fontWeight:
                                                                            FontWeight.w500,
                                                                        color: notifier.isDark
                                                                            ? Colors.white38
                                                                            : Colors.grey[500],
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),

                                      // ── 2. DRIVER CARD (full width) ───────────────
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: notifier.isDark
                                                ? const Color(0xff2C2C2E)
                                                : Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(18),
                                            border: Border.all(
                                              color: notifier.isDark
                                                  ? Colors.white
                                                      .withOpacity(0.07)
                                                  : Colors.grey.shade100,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(
                                                    notifier.isDark
                                                        ? 0.18
                                                        : 0.05),
                                                blurRadius: 14,
                                                offset: const Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              // ── Top: photo + info + fare ──────────
                                              Padding(
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                        14, 14, 14, 12),
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    // Rounded square photo + rating below
                                                    Column(
                                                      children: [
                                                        Stack(
                                                          children: [
                                                            ClipRRect(
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          12),
                                                              child: Container(
                                                                width: 56,
                                                                height: 56,
                                                                color: Colors
                                                                    .grey
                                                                    .shade200,
                                                                child: driverImage
                                                                        .isNotEmpty
                                                                    ? Image
                                                                        .network(
                                                                        driverImage,
                                                                        fit: BoxFit
                                                                            .cover,
                                                                        errorBuilder: (_, __, ___) => Icon(
                                                                            Icons
                                                                                .person_rounded,
                                                                            color:
                                                                                Colors.grey[400],
                                                                            size: 28),
                                                                      )
                                                                    : Icon(
                                                                        Icons
                                                                            .person_rounded,
                                                                        color: Colors.grey[
                                                                            400],
                                                                        size:
                                                                            28),
                                                              ),
                                                            ),
                                                            Positioned(
                                                              bottom: 3,
                                                              right: 3,
                                                              child: Container(
                                                                width: 11,
                                                                height: 11,
                                                                decoration:
                                                                    BoxDecoration(
                                                                  color: const Color(
                                                                      0xff22C55E),
                                                                  shape: BoxShape
                                                                      .circle,
                                                                  border: Border
                                                                      .all(
                                                                    color: notifier
                                                                            .isDark
                                                                        ? const Color(
                                                                            0xff232327)
                                                                        : Colors
                                                                            .white,
                                                                    width: 2,
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        const SizedBox(
                                                            height: 5),
                                                        Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            const Icon(
                                                                Icons
                                                                    .star_rounded,
                                                                size: 12,
                                                                color: Color(
                                                                    0xffF59E0B)),
                                                            const SizedBox(
                                                                width: 2),
                                                            Text(
                                                              driverRating > 0
                                                                  ? driverRating
                                                                      .toStringAsFixed(
                                                                          1)
                                                                  : 'New',
                                                              style: TextStyle(
                                                                fontFamily: AppFonts
                                                                    .fontFamily,
                                                                fontSize: 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                color: notifier
                                                                        .isDark
                                                                    ? Colors
                                                                        .white70
                                                                    : Colors.grey[
                                                                        700],
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(width: 12),
                                                    // Name + trips + vehicle pill
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            driverName
                                                                    .isNotEmpty
                                                                ? driverName
                                                                : 'Driver',
                                                            style: TextStyle(
                                                              fontFamily: AppFonts
                                                                  .fontFamily,
                                                              fontSize: 16,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color: notifier
                                                                  .textColor,
                                                              letterSpacing:
                                                                  -0.4,
                                                            ),
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                          if (vehicleName
                                                                  .isNotEmpty ||
                                                              driverTrips >
                                                                  0) ...[
                                                            const SizedBox(
                                                                height: 2),
                                                            Text(
                                                              [
                                                                if (vehicleName
                                                                    .isNotEmpty)
                                                                  vehicleName,
                                                                if (driverTrips >
                                                                    0)
                                                                  '${driverTrips.toInt()} trips',
                                                              ].join(' · '),
                                                              style: TextStyle(
                                                                fontFamily: AppFonts
                                                                    .fontFamily,
                                                                fontSize: 13,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                                color: notifier
                                                                        .isDark
                                                                    ? Colors
                                                                        .white38
                                                                    : Colors.grey[
                                                                        500],
                                                              ),
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            ),
                                                          ],
                                                          const SizedBox(
                                                              height: 8),
                                                          if (vehiclePlate
                                                              .isNotEmpty)
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      horizontal:
                                                                          10,
                                                                      vertical:
                                                                          5),
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: const Color(
                                                                    0xff1C1C2E),
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            8),
                                                              ),
                                                              child: Text(
                                                                vehiclePlate,
                                                                style:
                                                                    const TextStyle(
                                                                  fontFamily:
                                                                      'monospace',
                                                                  fontSize: 13,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  color: Colors
                                                                      .white,
                                                                  letterSpacing:
                                                                      1.4,
                                                                ),
                                                              ),
                                                            ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 10),
                                                    // ── Fare block (right) ────────────
                                                    Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .end,
                                                      children: [
                                                        Text(
                                                          'Trip Fare',
                                                          style: TextStyle(
                                                            fontFamily: AppFonts
                                                                .fontFamily,
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color: notifier
                                                                    .isDark
                                                                ? Colors.white38
                                                                : Colors
                                                                    .grey[500],
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            height: 2),
                                                        // Show the fare alone
                                                        // here — the green
                                                        // "+₹X tip" pill below
                                                        // already breaks out
                                                        // the tip, so using
                                                        // `totalFare`
                                                        // (=discountedFare+tip)
                                                        // double-displayed the
                                                        // tip portion.
                                                        Text(
                                                          '₹${discountedFare.toStringAsFixed(0)}',
                                                          style: TextStyle(
                                                            fontFamily: AppFonts
                                                                .fontFamily,
                                                            fontSize: 25,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: notifier
                                                                .textColor,
                                                            letterSpacing: -0.8,
                                                            height: 1.1,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            height: 6),
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal: 8,
                                                                  vertical: 4),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: const Color(
                                                                0xffFEF9C3),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        8),
                                                          ),
                                                          child: Text(
                                                            paymentname
                                                                    .isNotEmpty
                                                                ? paymentname
                                                                : 'Cash',
                                                            style:
                                                                const TextStyle(
                                                              fontFamily: AppFonts
                                                                  .fontFamily,
                                                              fontSize: 12,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              color: Color(
                                                                  0xff92400E),
                                                            ),
                                                          ),
                                                        ),
                                                        if (tipVal > 0) ...[
                                                          const SizedBox(
                                                              height: 4),
                                                          Container(
                                                            padding:
                                                                const EdgeInsets
                                                                    .symmetric(
                                                                    horizontal:
                                                                        8,
                                                                    vertical:
                                                                        4),
                                                            decoration:
                                                                BoxDecoration(
                                                              color: const Color(
                                                                  0xffDCFCE7),
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          8),
                                                            ),
                                                            child: Text(
                                                              '+₹${tipVal.toStringAsFixed(0)} tip',
                                                              style:
                                                                  const TextStyle(
                                                                fontFamily: AppFonts
                                                                    .fontFamily,
                                                                fontSize: 11,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                color: Color(
                                                                    0xff15803D),
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              // ── Divider ───────────────────────────
                                              Divider(
                                                height: 1,
                                                thickness: 1,
                                                color: notifier.isDark
                                                    ? Colors.white
                                                        .withValues(alpha: 0.07)
                                                    : const Color(0xffF1F3F5),
                                              ),
                                              // ── Call | Chat | OTP — full width ────
                                              IntrinsicHeight(
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: InkWell(
                                                        onTap: () {
                                                          HapticFeedback
                                                              .lightImpact();
                                                          _makingPhoneCall(
                                                              number:
                                                                  '${detail?.primaryCcode ?? ""}${detail?.primaryPhoneNo ?? ""}');
                                                        },
                                                        borderRadius:
                                                            const BorderRadius
                                                                .only(
                                                          bottomLeft:
                                                              Radius.circular(
                                                                  18),
                                                        ),
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  vertical: 13),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: notifier
                                                                    .isDark
                                                                ? const Color(
                                                                        0xff16A34A)
                                                                    .withValues(
                                                                        alpha:
                                                                            0.15)
                                                                : const Color(
                                                                    0xffDCFCE7),
                                                            borderRadius:
                                                                const BorderRadius
                                                                    .only(
                                                              bottomLeft: Radius
                                                                  .circular(18),
                                                            ),
                                                          ),
                                                          child: Column(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Icon(
                                                                  Icons
                                                                      .call_rounded,
                                                                  size: 18,
                                                                  color: notifier
                                                                          .isDark
                                                                      ? const Color(
                                                                          0xff4ADE80)
                                                                      : const Color(
                                                                          0xff16A34A)),
                                                              const SizedBox(
                                                                  height: 3),
                                                              Text(
                                                                'Call',
                                                                style:
                                                                    TextStyle(
                                                                  fontFamily:
                                                                      AppFonts
                                                                          .fontFamily,
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: notifier
                                                                          .isDark
                                                                      ? const Color(
                                                                          0xff4ADE80)
                                                                      : const Color(
                                                                          0xff16A34A),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    VerticalDivider(
                                                      width: 1,
                                                      thickness: 1,
                                                      color: notifier.isDark
                                                          ? Colors.white
                                                              .withValues(
                                                                  alpha: 0.07)
                                                          : const Color(
                                                              0xffF1F3F5),
                                                    ),
                                                    Expanded(
                                                      child: InkWell(
                                                        onTap: () {
                                                          HapticFeedback
                                                              .lightImpact();
                                                          Navigator.push(
                                                              context,
                                                              MaterialPageRoute(
                                                                  builder: (_) =>
                                                                      const ChatScreen()));
                                                        },
                                                        borderRadius:
                                                            BorderRadius.only(
                                                          bottomRight:
                                                              (!isInProgress &&
                                                                      otp
                                                                          .isNotEmpty)
                                                                  ? Radius.zero
                                                                  : const Radius
                                                                      .circular(
                                                                      18),
                                                        ),
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  vertical: 13),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: notifier
                                                                    .isDark
                                                                ? const Color(
                                                                        0xff276EF1)
                                                                    .withValues(
                                                                        alpha:
                                                                            0.15)
                                                                : const Color(
                                                                    0xffEFF6FF),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .only(
                                                              bottomRight: (!isInProgress &&
                                                                      otp
                                                                          .isNotEmpty)
                                                                  ? Radius.zero
                                                                  : const Radius
                                                                      .circular(
                                                                      18),
                                                            ),
                                                          ),
                                                          child: Column(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Icon(
                                                                  Icons
                                                                      .chat_bubble_rounded,
                                                                  size: 17,
                                                                  color: notifier
                                                                          .isDark
                                                                      ? const Color(
                                                                          0xff93C5FD)
                                                                      : const Color(
                                                                          0xff276EF1)),
                                                              const SizedBox(
                                                                  height: 3),
                                                              Text(
                                                                'Chat',
                                                                style:
                                                                    TextStyle(
                                                                  fontFamily:
                                                                      AppFonts
                                                                          .fontFamily,
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: notifier
                                                                          .isDark
                                                                      ? const Color(
                                                                          0xff93C5FD)
                                                                      : const Color(
                                                                          0xff276EF1),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    // ── OTP box (pre-ride only) ──
                                                    if (!isInProgress &&
                                                        otp.isNotEmpty) ...[
                                                      VerticalDivider(
                                                        width: 1,
                                                        thickness: 1,
                                                        color: notifier.isDark
                                                            ? Colors.white
                                                                .withValues(
                                                                    alpha: 0.07)
                                                            : const Color(
                                                                0xffF1F3F5),
                                                      ),
                                                      Expanded(
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  vertical: 11),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: notifier
                                                                    .isDark
                                                                ? const Color(
                                                                        0xffF59E0B)
                                                                    .withValues(
                                                                        alpha:
                                                                            0.12)
                                                                : const Color(
                                                                    0xffFFFBEB),
                                                            borderRadius:
                                                                const BorderRadius
                                                                    .only(
                                                              bottomRight:
                                                                  Radius
                                                                      .circular(
                                                                          18),
                                                            ),
                                                          ),
                                                          child: Column(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Text(
                                                                otp,
                                                                style:
                                                                    TextStyle(
                                                                  fontFamily:
                                                                      AppFonts
                                                                          .fontFamily,
                                                                  fontSize: 19,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w900,
                                                                  letterSpacing:
                                                                      3.0,
                                                                  color: notifier
                                                                          .isDark
                                                                      ? const Color(
                                                                          0xffFBBF24)
                                                                      : const Color(
                                                                          0xffD97706),
                                                                  height: 1.0,
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                  height: 3),
                                                              Text(
                                                                'Your OTP',
                                                                style:
                                                                    TextStyle(
                                                                  fontFamily:
                                                                      AppFonts
                                                                          .fontFamily,
                                                                  fontSize: 11,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: notifier
                                                                          .isDark
                                                                      ? const Color(0xffFBBF24).withValues(
                                                                          alpha:
                                                                              0.7)
                                                                      : const Color(
                                                                          0xffD97706),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),

                                      SizedBox(height: 12),

                                      // ── 4. ROUTE CARD ─────────────────────────────
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16),
                                        child: Container(
                                          padding: const EdgeInsets.fromLTRB(
                                              16, 14, 16, 14),
                                          decoration: BoxDecoration(
                                            color: notifier.isDark
                                                ? const Color(0xff2C2C2E)
                                                : Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(18),
                                            border: Border.all(
                                                color: notifier.isDark
                                                    ? Colors.white
                                                        .withOpacity(0.07)
                                                    : Colors.grey.shade100),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(
                                                    notifier.isDark
                                                        ? 0.15
                                                        : 0.04),
                                                blurRadius: 10,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: IntrinsicHeight(
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                // Timeline dots + line
                                                Column(
                                                  children: [
                                                    Container(
                                                      width: 12,
                                                      height: 12,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: notifier.isDark
                                                            ? Colors.white
                                                            : Colors.black,
                                                        boxShadow: [
                                                          BoxShadow(
                                                            color: (notifier
                                                                        .isDark
                                                                    ? Colors
                                                                        .white
                                                                    : Colors
                                                                        .black)
                                                                .withOpacity(
                                                                    0.3),
                                                            blurRadius: 6,
                                                            spreadRadius: 1,
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    Expanded(
                                                      child: Container(
                                                        width: 2,
                                                        margin: const EdgeInsets
                                                            .symmetric(
                                                            vertical: 4),
                                                        decoration:
                                                            BoxDecoration(
                                                          gradient:
                                                              LinearGradient(
                                                            begin: Alignment
                                                                .topCenter,
                                                            end: Alignment
                                                                .bottomCenter,
                                                            colors: [
                                                              Colors.grey
                                                                  .withOpacity(
                                                                      0.3),
                                                              const Color(
                                                                      0xffE7C334)
                                                                  .withOpacity(
                                                                      0.5),
                                                            ],
                                                          ),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(2),
                                                        ),
                                                      ),
                                                    ),
                                                    Container(
                                                      width: 12,
                                                      height: 12,
                                                      decoration: BoxDecoration(
                                                        color: theamcolor,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(4),
                                                        boxShadow: [
                                                          BoxShadow(
                                                            color: theamcolor
                                                                .withOpacity(
                                                                    0.4),
                                                            blurRadius: 6,
                                                            spreadRadius: 1,
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(width: 14),
                                                // Addresses
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      // Pickup
                                                      Text(
                                                        'Pickup',
                                                        style: TextStyle(
                                                          fontFamily: AppFonts
                                                              .fontFamily,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: notifier.isDark
                                                              ? Colors.white38
                                                              : Colors.grey
                                                                  .shade500,
                                                          letterSpacing: 0.2,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        picktitle.isNotEmpty
                                                            ? picktitle
                                                            : (picksubtitle
                                                                    .isNotEmpty
                                                                ? picksubtitle
                                                                : (addresspickup
                                                                        ?.toString() ??
                                                                    'Pickup')),
                                                        style: TextStyle(
                                                          fontFamily: AppFonts
                                                              .fontFamily,
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: notifier
                                                              .textColor,
                                                          height: 1.3,
                                                        ),
                                                        maxLines: 3,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                      if (picksubtitle
                                                          .isNotEmpty) ...[
                                                        Text(
                                                          picksubtitle,
                                                          style: TextStyle(
                                                            fontFamily: AppFonts
                                                                .fontFamily,
                                                            fontSize: 12,
                                                            color: notifier
                                                                    .isDark
                                                                ? Colors.white38
                                                                : Colors.grey
                                                                    .shade500,
                                                          ),
                                                          maxLines: 3,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ],
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                vertical: 10),
                                                        child: Divider(
                                                          height: 1,
                                                          color: notifier.isDark
                                                              ? Colors.white
                                                                  .withOpacity(
                                                                      0.08)
                                                              : Colors.grey
                                                                  .shade100,
                                                        ),
                                                      ),
                                                      // Drop
                                                      Text(
                                                        'Drop-off',
                                                        style: TextStyle(
                                                          fontFamily: AppFonts
                                                              .fontFamily,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: notifier.isDark
                                                              ? Colors.white38
                                                              : Colors.grey
                                                                  .shade500,
                                                          letterSpacing: 0.2,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        droptitle.isNotEmpty
                                                            ? droptitle
                                                            : (dropsubtitle
                                                                    .isNotEmpty
                                                                ? dropsubtitle
                                                                : (dropcontroller
                                                                        .text
                                                                        .isNotEmpty
                                                                    ? dropcontroller
                                                                        .text
                                                                    : 'Destination')),
                                                        style: TextStyle(
                                                          fontFamily: AppFonts
                                                              .fontFamily,
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: notifier
                                                              .textColor,
                                                          height: 1.3,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                      if (dropsubtitle
                                                          .isNotEmpty) ...[
                                                        Text(
                                                          dropsubtitle,
                                                          style: TextStyle(
                                                            fontFamily: AppFonts
                                                                .fontFamily,
                                                            fontSize: 12,
                                                            color: notifier
                                                                    .isDark
                                                                ? Colors.white38
                                                                : Colors.grey
                                                                    .shade500,
                                                          ),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),

                                      // ── SHARE ROW ─────────────────────────────────
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16),
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          onTap: () {
                                            final bookingId = detail?.id ?? '';
                                            final pickup = picktitle.isNotEmpty
                                                ? picktitle
                                                : (addresspickup?.toString() ??
                                                    '');
                                            final trackingUrl =
                                                detail?.trackingUrl ?? '';
                                            final trackLink = trackingUrl
                                                    .isNotEmpty
                                                ? '\n\nTrack my ride: $trackingUrl'
                                                : '';
                                            final box =
                                                context.findRenderObject()
                                                    as RenderBox?;
                                            Share.share(
                                              'I\'m on my way!\n\nDriver: $driverName\nBooking ID: #$bookingId\nFrom: $pickup\nTo: $droptitle\nFare: ₹${totalFare.toStringAsFixed(0)}$trackLink\n\nTracked via Pool Pal',
                                              subject:
                                                  'My Pool Pal Ride - #$bookingId',
                                              sharePositionOrigin: box != null
                                                  ? box.localToGlobal(
                                                          Offset.zero) &
                                                      box.size
                                                  : Rect.fromLTWH(
                                                      0, 0, 100, 100),
                                            );
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 18, vertical: 16),
                                            decoration: BoxDecoration(
                                              color: notifier.isDark
                                                  ? const Color(0xff2C2C2E)
                                                  : Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                              border: Border.all(
                                                  color: notifier.isDark
                                                      ? Colors.white
                                                          .withOpacity(0.07)
                                                      : Colors.grey.shade100),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withOpacity(
                                                          notifier.isDark
                                                              ? 0.18
                                                              : 0.04),
                                                  blurRadius: 12,
                                                  offset: const Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              children: [
                                                Container(
                                                  padding:
                                                      const EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: theamcolor
                                                        .withValues(alpha: 0.1),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                  ),
                                                  child: Icon(
                                                      Icons.share_outlined,
                                                      size: 20,
                                                      color: theamcolor),
                                                ),
                                                const SizedBox(width: 12),
                                                Text(
                                                  'Share Ride',
                                                  style: TextStyle(
                                                    fontFamily:
                                                        AppFonts.fontFamily,
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w700,
                                                    color: theamcolor,
                                                  ),
                                                ),
                                                const Spacer(),
                                                Icon(Icons.receipt_long_rounded,
                                                    size: 16,
                                                    color: notifier.isDark
                                                        ? Colors.white38
                                                        : Colors.grey[400]),
                                                const SizedBox(width: 5),
                                                Text(
                                                  '#${detail?.id ?? ""}',
                                                  style: TextStyle(
                                                    fontFamily:
                                                        AppFonts.fontFamily,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: notifier.isDark
                                                        ? Colors.white38
                                                        : Colors.grey[500],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),

                                      // ── CANCEL SWIPE ──────────────────────────────
                                      // Shown both pre-pickup AND during the ride; mid-trip
                                      // cancel routes through a separate endpoint that
                                      // recomputes a partial fare for distance covered.
                                      StatefulBuilder(
                                          builder: (context, setSwipeState) {
                                            final ActionSliderController
                                                sliderCtrl =
                                                ActionSliderController();

                                            return SafeArea(
                                              top: false,
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 16),
                                                child: ActionSlider.standard(
                                                  controller: sliderCtrl,
                                                  sliderBehavior:
                                                      SliderBehavior.stretch,
                                                  rolling: false,
                                                  width: double.infinity,
                                                  height: 60,
                                                  backgroundColor:
                                                      Colors.red.shade50,
                                                  toggleColor: Colors.red,
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.red
                                                          .withOpacity(0.25),
                                                      blurRadius: 12,
                                                      offset:
                                                          const Offset(0, 4),
                                                    ),
                                                  ],
                                                  loadingIcon: const SizedBox(
                                                    width: 28,
                                                    height: 28,
                                                    child:
                                                        CircularProgressIndicator(
                                                      color: Colors.white,
                                                      strokeWidth: 2.5,
                                                    ),
                                                  ),
                                                  successIcon: const Icon(
                                                    Icons.check_rounded,
                                                    color: Colors.white,
                                                    size: 28,
                                                  ),
                                                  icon: const Icon(
                                                    Icons.arrow_forward_rounded,
                                                    color: Colors.white,
                                                    size: 26,
                                                  ),
                                                  child: Text(
                                                    isInProgress
                                                        ? 'Swipe to cancel ride'
                                                        : 'Slide to cancel',
                                                    style: TextStyle(
                                                      fontFamily:
                                                          AppFonts.fontFamily,
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          Colors.red.shade600,
                                                      letterSpacing: -0.3,
                                                    ),
                                                  ),
                                                  action:
                                                      (sliderController) async {
                                                    sliderController.loading();
                                                    HapticFeedback
                                                        .mediumImpact();
                                                    cancelRasonRequestApiController.cancelReasonModel = null;
                                                    await cancelRasonRequestApiController.cancelreasonApi(
                                                      context,
                                                      requestId: request_id.isNotEmpty ? request_id : null,
                                                    );
                                                    await Future<void>.value().then((_) {
                                                      sliderController.reset();
                                                      if (cancelRasonRequestApiController.cancelReasonModel == null) return;
                                                      int selectedReasonIndex =
                                                          -1;
                                                      String cancelId = "";
                                                      bool isCancelling = false;
                                                      Get.bottomSheet(
                                                        isScrollControlled:
                                                            true,
                                                        StatefulBuilder(
                                                          builder: (context,
                                                              setSheetState) {
                                                            return Container(
                                                              height: MediaQuery.of(
                                                                          context)
                                                                      .size
                                                                      .height *
                                                                  0.7,
                                                              width: Get.width,
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: notifier
                                                                    .containercolore,
                                                                borderRadius:
                                                                    const BorderRadius
                                                                        .only(
                                                                  topLeft: Radius
                                                                      .circular(
                                                                          24),
                                                                  topRight: Radius
                                                                      .circular(
                                                                          24),
                                                                ),
                                                              ),
                                                              child: Column(
                                                                children: [
                                                                  const SizedBox(
                                                                      height:
                                                                          10),
                                                                  Center(
                                                                    child:
                                                                        Container(
                                                                      height: 4,
                                                                      width: 40,
                                                                      decoration: BoxDecoration(
                                                                          color: Colors.grey.withOpacity(
                                                                              0.3),
                                                                          borderRadius:
                                                                              BorderRadius.circular(10)),
                                                                    ),
                                                                  ),
                                                                  Expanded(
                                                                    child:
                                                                        Padding(
                                                                      padding: const EdgeInsets
                                                                          .symmetric(
                                                                          horizontal:
                                                                              20),
                                                                      child:
                                                                          Column(
                                                                        crossAxisAlignment:
                                                                            CrossAxisAlignment.start,
                                                                        children: [
                                                                          const SizedBox(
                                                                              height: 20),
                                                                          Text(
                                                                            "Why do you want to cancel?",
                                                                            style: TextStyle(
                                                                                fontFamily: AppFonts.fontFamily,
                                                                                fontSize: 22,
                                                                                fontWeight: FontWeight.w800,
                                                                                color: notifier.textColor,
                                                                                letterSpacing: -0.5,
                                                                                height: 1.1),
                                                                          ),
                                                                          const SizedBox(
                                                                              height: 6),
                                                                          Row(
                                                                            children: [
                                                                              Icon(Icons.location_on, color: theamcolor, size: 13),
                                                                              const SizedBox(width: 4),
                                                                              Expanded(
                                                                                child: Text(
                                                                                  '${picktitle.isEmpty ? addresspickup : picktitle} – $droptitle',
                                                                                  style: TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 13, color: Colors.grey[600]),
                                                                                  maxLines: 1,
                                                                                  overflow: TextOverflow.ellipsis,
                                                                                ),
                                                                              ),
                                                                            ],
                                                                          ),
                                                                          const SizedBox(height: 16),

                                                                          if (isInProgress) ...[
                                                                            Container(
                                                                              padding: const EdgeInsets.all(12),
                                                                              decoration: BoxDecoration(
                                                                                color: const Color(0xFFFFF8E1),
                                                                                borderRadius: BorderRadius.circular(10),
                                                                                border: Border.all(color: const Color(0xFFE7BA34)),
                                                                              ),
                                                                              child: Row(
                                                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                                                children: [
                                                                                  const Icon(Icons.info_outline, color: Color(0xFFE7BA34), size: 18),
                                                                                  const SizedBox(width: 8),
                                                                                  Expanded(
                                                                                    child: Text(
                                                                                      "Your ride has started. You'll only be charged for the distance covered so far.",
                                                                                      style: TextStyle(
                                                                                        fontFamily: AppFonts.fontFamily,
                                                                                        color: notifier.textColor,
                                                                                        fontSize: 12,
                                                                                        height: 1.3,
                                                                                      ),
                                                                                    ),
                                                                                  ),
                                                                                ],
                                                                              ),
                                                                            ),
                                                                            const SizedBox(height: 12),
                                                                          ],

                                                                          // ── Cancellation warning banner ──────────────────
                                                                          Builder(builder: (_) {
                                                                            final m = cancelRasonRequestApiController.cancelReasonModel;
                                                                            if (m == null) return const SizedBox.shrink();
                                                                            final charge = double.tryParse(m.cancellationCharge) ?? 0;
                                                                            return Container(
                                                                              margin: const EdgeInsets.only(bottom: 12),
                                                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                                                              decoration: BoxDecoration(
                                                                                color: const Color(0xFFFFF3CD),
                                                                                borderRadius: BorderRadius.circular(12),
                                                                                border: Border.all(color: const Color(0xFFFFD60A).withOpacity(0.6)),
                                                                              ),
                                                                              child: Column(
                                                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                                                children: [
                                                                                  Row(
                                                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                                                    children: [
                                                                                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFB45309), size: 18),
                                                                                      const SizedBox(width: 8),
                                                                                      Expanded(
                                                                                        child: Text(
                                                                                          m.cancellationWarning.isNotEmpty ? m.cancellationWarning : 'Cancelling may affect your account standing.',
                                                                                          style: const TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF92400E), height: 1.4),
                                                                                        ),
                                                                                      ),
                                                                                    ],
                                                                                  ),
                                                                                  if (charge > 0) ...[
                                                                                    const SizedBox(height: 8),
                                                                                    Container(
                                                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                                                      decoration: BoxDecoration(color: Colors.red.shade600, borderRadius: BorderRadius.circular(6)),
                                                                                      child: Text('Cancellation Fee: ₹${m.cancellationCharge}', style: const TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                                                                                    ),
                                                                                  ],
                                                                                  if (m.chargeDescription.isNotEmpty) ...[
                                                                                    const SizedBox(height: 6),
                                                                                    Text(m.chargeDescription, style: TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 11, color: Colors.brown.shade600, height: 1.4)),
                                                                                  ],
                                                                                ],
                                                                              ),
                                                                            );
                                                                          }),

                                                                          Expanded(
                                                                            child:
                                                                                StatefulBuilder(
                                                                              builder: (context, setListState) {
                                                                                return ListView.separated(
                                                                                  itemCount: cancelRasonRequestApiController.cancelReasonModel?.rideCancelList?.length ?? 0,
                                                                                  separatorBuilder: (_, __) => Divider(height: 1, color: notifier.isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade100),
                                                                                  itemBuilder: (context, idx) {
                                                                                    final reason = cancelRasonRequestApiController.cancelReasonModel!.rideCancelList![idx];
                                                                                    final bool isSelected = selectedReasonIndex == idx;
                                                                                    return ListTile(
                                                                                      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
                                                                                      title: Text(
                                                                                        reason.title ?? '',
                                                                                        style: TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 15, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500, color: notifier.textColor),
                                                                                      ),
                                                                                      trailing: Icon(
                                                                                        isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                                                                                        color: isSelected ? theamcolor : Colors.grey,
                                                                                        size: 20,
                                                                                      ),
                                                                                      onTap: () {
                                                                                        // Mutate the closure-captured vars, then rebuild both
                                                                                        // the list (radio button UI) and the outer sheet
                                                                                        // (so the Cancel button's disabled flag updates).
                                                                                        selectedReasonIndex = idx;
                                                                                        cancelId = reason.id?.toString() ?? '';
                                                                                        setListState(() {});
                                                                                        setSheetState(() {});
                                                                                      },
                                                                                    );
                                                                                  },
                                                                                );
                                                                              },
                                                                            ),
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  Padding(
                                                                    padding:
                                                                        const EdgeInsets
                                                                            .fromLTRB(
                                                                            20,
                                                                            8,
                                                                            20,
                                                                            16),
                                                                    child:
                                                                        Column(
                                                                      children: [
                                                                        ElevatedButton(
                                                                          style:
                                                                              ElevatedButton.styleFrom(
                                                                            backgroundColor:
                                                                                Colors.red,
                                                                            foregroundColor:
                                                                                Colors.white,
                                                                            elevation:
                                                                                0,
                                                                            minimumSize:
                                                                                const Size(double.infinity, 50),
                                                                            shape:
                                                                                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                                                          ),
                                                                          onPressed: selectedReasonIndex == -1 || isCancelling
                                                                              ? null
                                                                              : () async {
                                                                                  setSheetState(() => isCancelling = true);
                                                                                  // Mid-trip cancel: backend recomputes the partial fare
                                                                                  // for distance covered and pushes the customer into
                                                                                  // the normal payment screen via Vehicle_Ride_Start_End,
                                                                                  // so we don't perform the same socket cleanup /
                                                                                  // navigation the pre-pickup cancel does.
                                                                                  if (isInProgress) {
                                                                                    final coords = await _resolveCurrentCoords();
                                                                                    final mtValue = await vihicalMidtripCancelApiController.midtripCancelApi(
                                                                                      uid: useridgloable.toString(),
                                                                                      lat: coords.$1,
                                                                                      lon: coords.$2,
                                                                                      cancel_id: cancelId,
                                                                                      request_id: request_id.toString(),
                                                                                    );
                                                                                    if (mtValue == null || mtValue["Result"] != true) {
                                                                                      setSheetState(() => isCancelling = false);
                                                                                      return;
                                                                                    }
                                                                                    // Don't rely on the backend's Vehicle_Ride_Start_End
                                                                                    // (status=7) socket emit — the customer often receives
                                                                                    // a stale driver-heartbeat (status=5) instead, leaving
                                                                                    // the user stranded on this screen. Drive the same
                                                                                    // navigation the status==7 handler would.
                                                                                    if (!_rideEndNavigated && mounted) {
                                                                                      _rideEndNavigated = true;
                                                                                      if (Get.isBottomSheetOpen == true) Get.back();
                                                                                      final detail = vihicalDriverDetailApiController
                                                                                          .vihicalDriverDetailModel?.acceptedDDetail;
                                                                                      final rId = detail?.id?.toString().isNotEmpty == true
                                                                                          ? detail!.id.toString()
                                                                                          : request_id;
                                                                                      final bType = detail?.bookingType?.isNotEmpty == true
                                                                                          ? detail!.bookingType!
                                                                                          : "taxi";
                                                                                      final paymentLower = paymentname.trim().toLowerCase();
                                                                                      final isCashOrWallet = paymentLower == 'cash' ||
                                                                                          paymentLower.contains('wallet') ||
                                                                                          paymentLower.isEmpty;
                                                                                      ridecompleterequestid = rId;
                                                                                      keepSocketAlive = true;
                                                                                      _ensureSocketJoined();
                                                                                      if (isCashOrWallet) {
                                                                                        Get.offAll(() => RideCompletedDetailsScreen(
                                                                                              requestId: rId,
                                                                                              bookingType: bType,
                                                                                            ));
                                                                                      } else {
                                                                                        if (!RideCompletePaymentScreen.isOpen) {
                                                                                          Get.offAll(() => RideCompletePaymentScreen(
                                                                                                requestId: rId,
                                                                                                bookingType: bType,
                                                                                              ));
                                                                                        }
                                                                                      }
                                                                                    } else {
                                                                                      Get.back();
                                                                                    }
                                                                                    return;
                                                                                  }
                                                                                  final value = await vihicalCancelRideApiController.vihicalcancelapi(
                                                                                    uid: useridgloable.toString(),
                                                                                    lat: lathomecurrent.toString(),
                                                                                    lon: longhomecurrent.toString(),
                                                                                    cancel_id: cancelId,
                                                                                    request_id: request_id.toString(),
                                                                                  );
                                                                                  // Emit cancel socket with uid + full driver list from
                                                                                  // the cancel API response (not the single accepted
                                                                                  // driver_id — the server fans this out to all drivers
                                                                                  // in the original bid so they can dismiss their cards).
                                                                                  // Only emit on a successful API response — otherwise
                                                                                  // the server hasn't recorded the cancel and we'd be
                                                                                  // sending a stale/invalid driver list.
                                                                                  // Only proceed with cleanup + navigation when
                                                                                  // the server confirms the cancel succeeded.
                                                                                  if (value == null || value["Result"] != true) {
                                                                                    setSheetState(() => isCancelling = false);
                                                                                    return;
                                                                                  }
                                                                                  // Emit BEFORE removing listeners / disconnecting so
                                                                                  // the packet is flushed to the server while the socket
                                                                                  // is still open. resetSocketState() (disconnect) is
                                                                                  // deferred 500 ms so the TCP stack has time to send it.
                                                                                  debugPrint('[cancel] socket.connected=${socket.connected}, emitting Vehicle_Ride_Cancel to driverid=${value["driverid"]}');
                                                                                  try {
                                                                                    socket.emit('Vehicle_Ride_Cancel', {
                                                                                      'uid': "$useridgloable",
                                                                                      'request_id': request_id.toString(),
                                                                                      'driverid': value["driverid"],
                                                                                    });
                                                                                    debugPrint('[cancel] Vehicle_Ride_Cancel emitted');
                                                                                  } catch (e) {
                                                                                    debugPrint('[cancel] emit failed: $e');
                                                                                  }
                                                                                  Get.find<UpcomingRequestController>().allRequestDataModelupcoming.value = null;
                                                                                  socket.off('acceptvehrequest$useridgloable');
                                                                                  socket.off('Vehicle_D_IAmHere');
                                                                                  socket.off('V_Driver_Location$useridgloable');
                                                                                  socket.off('Vehicle_Accept_Cancel$useridgloable');
                                                                                  socket.off('Vehicle_Ride_Start_End$useridgloable');
                                                                                  socket.off('Vehicle_Ride_OTP');
                                                                                  socket.off('Vehicle_Ride_Payment$useridgloable');
                                                                                  socket.off('Ride_Complete_Notify');
                                                                                  // Navigate first, reset socket after a short delay so
                                                                                  // the Vehicle_Ride_Cancel emit is fully sent before
                                                                                  // the connection is dropped.
                                                                                  Get.offAll(() => BottomNavBarScreen(selectvihical: false));
                                                                                  Future.delayed(
                                                                                    const Duration(milliseconds: 500),
                                                                                    resetSocketState,
                                                                                  );
                                                                                },
                                                                          child: isCancelling
                                                                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                                                              : Text(
                                                                                  'Cancel Ride',
                                                                                  style: TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 16, fontWeight: FontWeight.w700),
                                                                                ),
                                                                        ),
                                                                        const SizedBox(
                                                                            height:
                                                                                8),
                                                                        OutlinedButton(
                                                                          style:
                                                                              OutlinedButton.styleFrom(
                                                                            foregroundColor:
                                                                                notifier.textColor,
                                                                            minimumSize:
                                                                                const Size(double.infinity, 48),
                                                                            side:
                                                                                BorderSide(color: notifier.isDark ? Colors.white24 : Colors.grey.shade300),
                                                                            shape:
                                                                                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                                                          ),
                                                                          onPressed: () =>
                                                                              Get.back(),
                                                                          child:
                                                                              Text(
                                                                            'Continue Ride',
                                                                            style: TextStyle(
                                                                                fontFamily: AppFonts.fontFamily,
                                                                                fontSize: 14,
                                                                                fontWeight: FontWeight.w600,
                                                                                color: notifier.textColor),
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            );
                                                          },
                                                        ),
                                                      );
                                                    });
                                                  },
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      const SizedBox(height: 28),
                                    ],
                                  ),
                                ),
                              ), // Flexible / SingleChildScrollView
                            ],
                          ), // outer Column
                        );
                      }, // ValueListenableBuilder builder
                    ); // ValueListenableBuilder
                  },
                ), // DraggableScrollableSheet
              ], // Stack children
            ); // Stack return
          },
        ),
      ), // Scaffold
    ); // PopScope
  }

  Widget _buildTipButton(BuildContext context, int amount) {
    bool isSelected = _selectedTipAmount == amount;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTipAmount = amount;
        });
      },
      child: Container(
        width: 44,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.blue[100]
              : Color(0xFF2A59FF).withOpacity(0.2),
          borderRadius: BorderRadius.circular(8.0),
          border: isSelected
              ? Border.all(color: Colors.blue[700]!, width: 1.5)
              : null,
        ),
        child: Text(
          '₹$amount',
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            letterSpacing: -0.55,
            height: 1.02,
            fontSize: 16.0,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.blue[700] : Colors.grey[700],
          ),
        ),
      ),
    );
  }
}

// driverdetailbottomsheet(){
// driverdetailbottomsheet(){
//   VihicalDriverDetailApiController vihicalDriverDetailApiController = Get.put(VihicalDriverDetailApiController());
//
//   return GetBuilder<VihicalDriverDetailApiController>(builder: (vihicalDriverDetailApiController) {
//     return Container(
//       height: 500,
//       decoration: const BoxDecoration(
//           color: Colors.red,
//           borderRadius: BorderRadius.only(topLeft: Radius.circular(15),topRight: Radius.circular(15))
//       ),
//     );
//   },);
//
// }

List prefrence = [];
List language = [];

driverdetailbottomsheet() {
  // VihicalDriverDetailApiController vihicalDriverDetailApiController = Get.put(VihicalDriverDetailApiController());
  DriverDetailApiController driverDetailApiController =
      Get.put(DriverDetailApiController());

  print("++++++:-------popopopopo+++++:---- ${driver_id.toString()}");

  driverDetailApiController.driverdetailApi(d_id: driver_id.toString()).then(
    (value) {
      prefrence = [];
      language = [];
      final dDetail = driverDetailApiController.driverDetailApiModel?.dDetail;
      if (dDetail == null) return null;
      prefrence = (dDetail.prefrenceName ?? '').toString().split(",");
      language = (dDetail.language ?? '').toString().split(",");

      return Get.bottomSheet(
        isScrollControlled: true,
        StatefulBuilder(
          builder: (context, setState) {
            return GetBuilder<DriverDetailApiController>(
              builder: (driverDetailApiController) {
                return Container(
                  constraints: BoxConstraints(
                    maxHeight: Get.height * 0.75,
                  ),
                  decoration: BoxDecoration(
                    color: notifier.containercolore,
                    borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(15),
                        topRight: Radius.circular(15)),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              height: 150,
                              width: Get.width,
                              decoration: BoxDecoration(
                                  // color: Colors.red,
                                  borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(15),
                                      topRight: Radius.circular(15)),
                                  image: DecorationImage(
                                      image: NetworkImage(
                                          "${driverDetailApiController.driverDetailApiModel?.dDetail?.vehicleImage}"),
                                      fit: BoxFit.cover)),
                            ),
                            Positioned(
                              left: 20,
                              bottom: -35,
                              child: Container(
                                height: 80,
                                width: 80,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    image: DecorationImage(
                                        image: NetworkImage(
                                            "${driverDetailApiController.driverDetailApiModel?.dDetail?.profileImage}"),
                                        fit: BoxFit.cover)),
                              ),
                            )
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 15, right: 15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              const SizedBox(
                                height: 50,
                              ),
                              Text(
                                "${driverDetailApiController.driverDetailApiModel?.dDetail?.firstName} ${driverDetailApiController.driverDetailApiModel?.dDetail?.lastName}",
                                style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    letterSpacing: -0.55,
                                    height: 1.02,
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: notifier.textColor),
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Column(
                                    children: [
                                      Text(
                                        "Rating".tr,
                                        style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            letterSpacing: -0.55,
                                            height: 1.02,
                                            fontSize: 17,
                                            color: notifier.textColor),
                                      ),
                                      const SizedBox(
                                        height: 10,
                                      ),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.start,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Padding(
                                              padding:
                                                  const EdgeInsets.only(top: 1),
                                              child: Text(
                                                "${driverDetailApiController.driverDetailApiModel?.dDetail?.rating}",
                                                style: TextStyle(
                                                    fontFamily:
                                                        AppFonts.fontFamily,
                                                    letterSpacing: -0.55,
                                                    height: 1.02,
                                                    fontSize: 19,
                                                    fontWeight: FontWeight.bold,
                                                    color: notifier.textColor),
                                              )),
                                          const SizedBox(
                                            width: 5,
                                          ),
                                          SvgPicture.asset(
                                            "assets/svgpicture/star-fill.svg",
                                            height: 20,
                                          ),
                                          // Icon(Icons.star,color: Colors.yellow,size: 20,)
                                        ],
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  Container(
                                    height: 60,
                                    width: 2,
                                    color: Colors.grey.withOpacity(0.4),
                                  ),
                                  const Spacer(),
                                  Column(
                                    children: [
                                      Text(
                                        "Trips".tr,
                                        style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            letterSpacing: -0.55,
                                            height: 1.02,
                                            fontSize: 17,
                                            color: notifier.textColor),
                                      ),
                                      const SizedBox(
                                        height: 10,
                                      ),
                                      Text(
                                        "${driverDetailApiController.driverDetailApiModel?.dDetail?.totCompleteOrder}",
                                        style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            letterSpacing: -0.55,
                                            height: 1.02,
                                            fontSize: 19,
                                            fontWeight: FontWeight.bold,
                                            color: notifier.textColor),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  Container(
                                    height: 60,
                                    width: 2,
                                    color: Colors.grey.withOpacity(0.4),
                                  ),
                                  const Spacer(),
                                  Column(
                                    children: [
                                      Text(
                                        "Joined".tr,
                                        style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            letterSpacing: -0.55,
                                            height: 1.02,
                                            fontSize: 17,
                                            color: notifier.textColor),
                                      ),
                                      const SizedBox(
                                        height: 10,
                                      ),
                                      Text(
                                        "${driverDetailApiController.driverDetailApiModel?.dDetail?.joinDate.toString().split(" ").first}",
                                        style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            letterSpacing: -0.55,
                                            height: 1.02,
                                            fontSize: 19,
                                            fontWeight: FontWeight.bold,
                                            color: notifier.textColor),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Text(
                                "Language".tr,
                                style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    letterSpacing: -0.55,
                                    height: 1.02,
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: notifier.textColor),
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Wrap(
                                // spacing: 13,
                                runSpacing: 13,
                                // alignment: WrapAlignment.start,
                                // clipBehavior: Clip.none,
                                // crossAxisAlignment: WrapCrossAlignment.start,
                                // runAlignment: WrapAlignment.start,
                                spacing: 10,
                                // runSpacing: 5,
                                alignment: WrapAlignment.start,
                                clipBehavior: Clip.none,
                                crossAxisAlignment: WrapCrossAlignment.start,
                                runAlignment: WrapAlignment.start,
                                children: [
                                  for (int a = 0; a < language.length; a++)
                                    Builder(builder: (context) {
                                      return Container(
                                        height: 40,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 15, vertical: 8),
                                        // width: 100,
                                        // width: 50,
                                        // width: 10,
                                        decoration: BoxDecoration(
                                            border:
                                                Border.all(color: Colors.grey),
                                            borderRadius:
                                                BorderRadius.circular(25)),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              "${language[a]}",
                                              style: TextStyle(
                                                  fontFamily:
                                                      AppFonts.fontFamily,
                                                  letterSpacing: -0.55,
                                                  height: 1.02,
                                                  color: notifier.textColor),
                                            ),
                                          ],
                                        ),
                                      );
                                    })
                                ],
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Text(
                                "Preference".tr,
                                style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    letterSpacing: -0.55,
                                    height: 1.02,
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: notifier.textColor),
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Wrap(
                                // spacing: 13,
                                runSpacing: 13,
                                // alignment: WrapAlignment.start,
                                // clipBehavior: Clip.none,
                                // crossAxisAlignment: WrapCrossAlignment.start,
                                // runAlignment: WrapAlignment.start,
                                spacing: 10,
                                // runSpacing: 5,
                                alignment: WrapAlignment.start,
                                clipBehavior: Clip.none,
                                crossAxisAlignment: WrapCrossAlignment.start,
                                runAlignment: WrapAlignment.start,
                                children: [
                                  for (int a = 0; a < prefrence.length; a++)
                                    Builder(builder: (context) {
                                      return Container(
                                        height: 40,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 15, vertical: 4),
                                        // width: 100,
                                        // width: 50,
                                        // width: 10,
                                        decoration: BoxDecoration(
                                            border:
                                                Border.all(color: Colors.grey),
                                            borderRadius:
                                                BorderRadius.circular(25)),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              "${prefrence[a]}",
                                              style: TextStyle(
                                                  fontFamily:
                                                      AppFonts.fontFamily,
                                                  letterSpacing: -0.55,
                                                  height: 1.02,
                                                  color: notifier.textColor),
                                            ),
                                          ],
                                        ),
                                      );
                                    })
                                ],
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
          },
        ),
      );
    },
  );

  // prefrence = [];
  // language = [];
  // prefrence = vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.prefrenceName.toString().split(",");
  // language = vihicalDriverDetailApiController.vihicalDriverDetailModel?.acceptedDDetail?.language.toString().split(",");
}

// ---------------------------------------------------------------------------
// Reusable action button for the driver detail panel
// ---------------------------------------------------------------------------
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color labelColor;
  final Color background;
  final Color? shadow;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.labelColor,
    required this.background,
    required this.onTap,
    this.shadow,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            height: 54,
            decoration: shadow != null
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: shadow!,
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  )
                : null,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 21, color: iconColor),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: labelColor,
                    letterSpacing: -0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  final double progress;
  final Color color;

  _RipplePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width * 0.45;

    // Draw 3 staggered ripple rings
    for (int i = 0; i < 3; i++) {
      final delay = i / 3.0;
      final p = ((progress - delay) % 1.0 + 1.0) % 1.0;
      final radius = maxRadius * p;
      final opacity = (1.0 - p) * 0.35;
      final paint = Paint()
        ..color = color.withOpacity(opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0 + (1.0 - p) * 4;
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) =>
      old.progress != progress || old.color != color;
}

class _MapIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _MapIconButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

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
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'GoogleSans',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapCtrlBtn extends StatelessWidget {
  final IconData? icon;
  final String? label;
  final VoidCallback onTap;

  const _MapCtrlBtn({this.icon, this.label, required this.onTap})
      : assert(icon != null || label != null);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 14,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Center(
          child: icon != null
              ? Icon(icon, size: 22, color: const Color(0xFF1A1A1A))
              : Text(
                  label!,
                  style: const TextStyle(
                    fontFamily: 'GoogleSans',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Nav HUD helpers — DriverDetailScreen
// ─────────────────────────────────────────────────────────────────────────────

IconData _dNavBannerIcon(String maneuver) {
  final m = maneuver.toLowerCase();
  if (m.contains('uturn')) return Icons.u_turn_left;
  if (m.contains('roundabout')) return Icons.roundabout_right;
  if (m.contains('slight_right') ||
      (m.contains('slight') && m.contains('right')))
    return Icons.turn_slight_right;
  if (m.contains('slight_left') || (m.contains('slight') && m.contains('left')))
    return Icons.turn_slight_left;
  if (m.contains('sharp_right')) return Icons.turn_right;
  if (m.contains('sharp_left')) return Icons.turn_left;
  if (m.contains('right')) return Icons.turn_right;
  if (m.contains('left')) return Icons.turn_left;
  if (m.contains('merge')) return Icons.merge;
  if (m.contains('fork_right')) return Icons.fork_right;
  if (m.contains('fork_left')) return Icons.fork_left;
  if (m.contains('ferry')) return Icons.directions_boat;
  if (m.contains('ramp')) return Icons.ramp_right;
  return Icons.straight;
}

Color _dNavBannerBgColor(String maneuver) {
  final m = maneuver.toLowerCase();
  if (m.contains('ramp') ||
      m.contains('merge') ||
      m.contains('fork') ||
      m.contains('ferry') ||
      m.contains('onramp') ||
      m.contains('offramp')) {
    return const Color(0xFF1A8A4C);
  }
  return const Color(0xFF276EF1);
}

String _dNavFmtDist(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}

class _DDNavBanner extends StatelessWidget {
  final String maneuver;
  final String instruction;
  final double distanceM;

  const _DDNavBanner({
    required this.maneuver,
    required this.instruction,
    required this.distanceM,
  });

  @override
  Widget build(BuildContext context) {
    final iconBg = _dNavBannerBgColor(maneuver);
    final icon = _dNavBannerIcon(maneuver);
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
                fontFamily: 'GoogleSans',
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
            _dNavFmtDist(distanceM),
            style: const TextStyle(
              fontFamily: 'GoogleSans',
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
