// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:poolpal/api_code/coupon_payment_api_contoller.dart';
import 'package:poolpal/app_screen/dosti/dosti_search_screen.dart';
import 'package:poolpal/app_screen/map_location_picker_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/common_code/socket_service.dart'
    show socket, ensureCustomerSocketConnected;
import 'package:poolpal/payment_screen/razorpay.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:poolpal/utills/api_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color _kDostiOrange = Color(0xFFF47024);

class DostiBookingScreen extends StatefulWidget {
  final DostiRide ride;
  const DostiBookingScreen({super.key, required this.ride});

  @override
  State<DostiBookingScreen> createState() => _DostiBookingScreenState();
}

// A single named stop on the ride route (origin, waypoint, or destination)
class _RideStop {
  final String address;
  final double lat;
  final double lng;
  final String type; // 'origin' | 'waypoint' | 'destination'
  // Seconds of driving from the trip's origin to this stop. 0 for the
  // origin itself; sum of leg durations for waypoints/destination. Used
  // to compute the planned arrival time = departure_datetime + this.
  final int secondsFromOrigin;
  const _RideStop({
    required this.address,
    required this.lat,
    required this.lng,
    required this.type,
    this.secondsFromOrigin = 0,
  });
}

class _DostiBookingScreenState extends State<DostiBookingScreen> {
  int _seats = 1;
  bool _loading = false;

  // Per-seat passenger controllers: index 0 = seat 1, etc.
  final List<TextEditingController> _passengerNameCtrl = [];
  final List<TextEditingController> _passengerPhoneCtrl = [];

  // ── Boarding & alighting stops ───────────────────────────────
  late List<_RideStop> _stops; // built from ride in initState
  _RideStop? _boardingStop;
  _RideStop? _alightingStop;

  // ── Custom pickup offer ──────────────────────────────────────
  bool _wantPickup = false;
  String _pickupAddress = '';
  double? _pickupLat, _pickupLng;
  final _offerCtrl = TextEditingController();

  // ── Advance payment (Razorpay) state ─────────────────────────
  int _quickThresholdHours = 3;
  double _advanceAmount = 0;
  bool _settingsLoaded = false;
  final RazorPayClass _razor = RazorPayClass();
  bool _payInFlight = false;

  // ── Leg-based pricing state ──────────────────────────────────
  // Filled by /dosti/quote_leg whenever boarding/alighting/seats change.
  // Falls back to the ride's full-route price when not yet quoted.
  double? _legPricePerSeat;
  double? _legKm;
  int? _freeSeatsOnLeg;
  bool _quoteInFlight = false;
  int _quoteSeq = 0;

  // ── Live driver tracking (Phase 2) ───────────────────────────
  // Updated by `dosti_ride_progress` socket events while the ride is in
  // progress. _liveDelaySeconds is signed: positive = running late vs the
  // planned schedule, negative = ahead. _livePassedStopIdx is the index of
  // the last stop the driver has reached (driver currently sitting at or
  // just past it); anything <= this index renders as "Arrived".
  // _liveActive flips true on first event and stays true until the screen
  // is disposed — used so the UI only switches to live-ETA mode after we
  // actually have driver data.
  bool _liveActive = false;
  int _liveDelaySeconds = 0;
  int _livePassedStopIdx = -1;
  DateTime? _liveTimestamp;

  // A 0 quote means we couldn't compute the leg (missing polyline, same
  // boarding/alighting, etc.) — fall back to the ride's full-route price
  // rather than showing ₹0 in the UI.
  double get _effectivePricePerSeat =>
      ((_legPricePerSeat ?? 0) > 0)
          ? _legPricePerSeat!
          : widget.ride.pricePerSeat;

  // True when the customer arrived from a partial-leg search and the server
  // sent back searched_from/to addresses. Drives the top route card display
  // and the "Continues to …" hint below the leg endpoints.
  bool get _showPartial =>
      widget.ride.isPartialLeg &&
      (widget.ride.searchedFromAddress?.isNotEmpty ?? false) &&
      (widget.ride.searchedToAddress?.isNotEmpty ?? false);

  // Leg-aware available seat count — the global ride.availableSeats counter
  // can read 0 when a ride is "fully booked" by the counter but still has
  // capacity on a specific leg (segment-based seating). Prefer the live
  // quote value when we have one, fall back to the search-card value, and
  // only then to the global counter.
  int get _effectiveAvailableSeats =>
      _freeSeatsOnLeg
      ?? widget.ride.freeSeatsOnLeg
      ?? widget.ride.availableSeats;

  static String get _dostiBase => '${Config.imageurl}dosti/';

  bool get _isAdvanceRide {
    try {
      final dep = DateTime.parse(widget.ride.departureDateTime).toLocal();
      final cutoff = DateTime.now().add(Duration(hours: _quickThresholdHours));
      return dep.isAfter(cutoff);
    } catch (_) {
      return false;
    }
  }

  bool get _needsAdvancePayment =>
      _settingsLoaded && _isAdvanceRide && _advanceAmount > 0;

  @override
  void initState() {
    super.initState();
    _syncPassengerControllers(1);
    _buildStops();
    _offerCtrl.addListener(() => setState(() {}));
    _razor.initiateRazorPay(
      handlePaymentSuccess: _onRazorpaySuccess,
      handlePaymentError: _onRazorpayError,
      handleExternalWallet: (ExternalWalletResponse _) {},
    );
    _loadDostiSettings();
    _fetchLegQuote();
    _attachLiveProgress();
    _prefillFirstPassengerFromProfile();
  }

  // Pre-fill passenger 1 (the booker themselves) with the logged-in
  // customer's name and phone from SharedPreferences. The user can
  // edit or clear via the trailing X. Extra seats stay blank since
  // they're for other passengers.
  Future<void> _prefillFirstPassengerFromProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('userLogin');
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final name = '${decoded['name'] ?? ''}'.trim();
      final phone = '${decoded['phone'] ?? ''}'.trim();
      if (!mounted || _passengerNameCtrl.isEmpty) return;
      if (name.isNotEmpty && _passengerNameCtrl[0].text.isEmpty) {
        _passengerNameCtrl[0].text = name;
      }
      if (phone.isNotEmpty && _passengerPhoneCtrl[0].text.isEmpty) {
        _passengerPhoneCtrl[0].text = phone;
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  // ── Live progress wiring (Phase 2) ─────────────────────────────────────
  // Join the per-ride socket room and listen for `dosti_ride_progress`
  // updates. We don't care if the ride is currently in motion — joining
  // is cheap and the listener stays silent until the driver actually
  // starts emitting locations. When the screen unmounts, we leave the
  // room and detach the listener so we don't leak handlers.
  Future<void> _attachLiveProgress() async {
    try {
      await ensureCustomerSocketConnected();
      socket.emit('join_dosti_ride_room', {'ride_id': widget.ride.id});
      socket.off('dosti_ride_progress');
      socket.on('dosti_ride_progress', _onRideProgress);
      debugPrint('🛰 [LiveETA] joined dosti_ride_${widget.ride.id}');
    } catch (e) {
      debugPrint('🛰 [LiveETA] attach failed: $e');
    }
  }

  void _detachLiveProgress() {
    try {
      socket.off('dosti_ride_progress', _onRideProgress);
      socket.emit('leave_dosti_ride_room', {'ride_id': widget.ride.id});
    } catch (_) {}
  }

  void _onRideProgress(dynamic data) {
    if (!mounted || data == null) return;
    if ('${data['ride_id']}' != '${widget.ride.id}') return;

    final lat = double.tryParse('${data['latitude'] ?? ''}');
    final lng = double.tryParse('${data['longitude'] ?? ''}');
    final etaSec = int.tryParse('${data['next_eta_seconds'] ?? ''}') ?? 0;
    if (lat == null || lng == null) return;

    // Pick the stop the driver is closest to. This is "where the driver
    // currently is", not "next target" — anything <= this index in the
    // ride's ordered stops list counts as already reached. If the driver
    // is far from every stop (mid-leg), the closest is still the most
    // recently passed one in practice.
    int closestIdx = 0;
    double bestDist = double.infinity;
    for (var i = 0; i < _stops.length; i++) {
      final s = _stops[i];
      final d = _haversineMeters(lat, lng, s.lat, s.lng);
      if (d < bestDist) {
        bestDist = d;
        closestIdx = i;
      }
    }

    // If the driver is within ~150m of the closest stop, treat that stop
    // as "arrived/at". The next target is the following stop. Otherwise
    // the driver is mid-leg and the next target is still closestIdx + 1.
    final atStop = bestDist < 150;
    final nextTargetIdx = atStop
        ? (closestIdx + 1).clamp(0, _stops.length - 1)
        : (closestIdx + 1).clamp(0, _stops.length - 1);

    // Compute delay against the target stop. liveArrival = wall-clock now
    // + backend's reported eta_seconds. plannedArrival = departure +
    // secondsFromOrigin for the target stop.
    int delay = 0;
    try {
      final dep = DateTime.parse(widget.ride.departureDateTime).toLocal();
      final target = _stops[nextTargetIdx];
      final planned = dep.add(Duration(seconds: target.secondsFromOrigin));
      final live = DateTime.now().add(Duration(seconds: etaSec));
      delay = live.difference(planned).inSeconds;
    } catch (_) {}

    setState(() {
      _liveActive = true;
      _liveDelaySeconds = delay;
      _livePassedStopIdx = atStop ? closestIdx : closestIdx - 1;
      _liveTimestamp = DateTime.now();
    });
  }

  double _haversineMeters(
      double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLon = (lon2 - lon1) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  // Re-quote the leg whenever boarding/alighting/seats change so the
  // displayed price reflects the actual distance the customer will travel.
  // _quoteSeq guards against out-of-order responses if the user toggles
  // stops rapidly.
  Future<void> _fetchLegQuote() async {
    final b = _boardingStop;
    final a = _alightingStop;
    debugPrint('🎯 [QuoteLeg] called: boarding="${b?.address.split(",").first}" '
        '(${b?.lat},${b?.lng}) → alighting="${a?.address.split(",").first}" '
        '(${a?.lat},${a?.lng}) seats=$_seats');
    if (b == null || a == null || b.address == a.address) {
      debugPrint('🎯 [QuoteLeg] EARLY RETURN (b=$b, a=$a, sameAddr=${b?.address == a?.address})');
      return;
    }
    final mySeq = ++_quoteSeq;
    setState(() => _quoteInFlight = true);
    try {
      final body = jsonEncode({
        'ride_id'      : widget.ride.id,
        'boarding_lat' : b.lat,
        'boarding_lng' : b.lng,
        'alighting_lat': a.lat,
        'alighting_lng': a.lng,
        'seats'        : _seats,
      });
      debugPrint('🎯 [QuoteLeg] POST ${_dostiBase}quote_leg body=$body');
      final res = await ApiHandler.post(
        '${_dostiBase}quote_leg',
        headers: {'Content-Type': 'application/json'},
        body: body,
        context: null,
        showErrorSnackbar: false,
        timeout: const Duration(seconds: 8),
      );
      debugPrint('🎯 [QuoteLeg] resp success=${res.success} data=${res.dataAsMap}');
      if (!mounted || mySeq != _quoteSeq) {
        debugPrint('🎯 [QuoteLeg] discarded (mounted=$mounted, seq=$mySeq vs $_quoteSeq)');
        return;
      }
      if (res.success && res.dataAsMap != null) {
        final d = res.dataAsMap!['data'] as Map<String, dynamic>?;
        if (d != null) {
          setState(() {
            _legPricePerSeat =
                double.tryParse('${d['price_per_seat'] ?? ''}');
            _legKm = double.tryParse('${d['leg_km'] ?? ''}');
            _freeSeatsOnLeg =
                int.tryParse('${d['free_seats_on_leg'] ?? ''}');
          });
          debugPrint('🎯 [QuoteLeg] applied legPrice=$_legPricePerSeat legKm=$_legKm freeSeats=$_freeSeatsOnLeg');
        }
      }
    } catch (e, st) {
      debugPrint('🎯 [QuoteLeg] EXCEPTION: $e\n$st');
    } finally {
      if (mounted && mySeq == _quoteSeq) {
        setState(() => _quoteInFlight = false);
      }
    }
  }

  Future<void> _loadDostiSettings() async {
    try {
      final res = await ApiHandler.get(
        '${_dostiBase}settings_public',
        context: null,
        showErrorSnackbar: false,
        timeout: const Duration(seconds: 8),
      );
      if (!mounted) return;
      if (res.success && res.dataAsMap != null) {
        final s = res.dataAsMap!['settings'] as Map<String, dynamic>?;
        setState(() {
          _quickThresholdHours =
              int.tryParse('${s?['quick_ride_threshold_hours']}') ?? 3;
          _advanceAmount =
              double.tryParse('${s?['advance_payment_amount']}') ?? 0;
          _settingsLoaded = true;
        });
      } else {
        setState(() => _settingsLoaded = true);
      }
    } catch (_) {
      if (mounted) setState(() => _settingsLoaded = true);
    }
  }

  void _buildStops() {
    final ride = widget.ride;
    // Walk the waypoints in order, accumulating leg durations so each
    // stop knows how many seconds it sits past the origin. The driver
    // app stores leg_duration on each waypoint and the final
    // destination leg as { __dest_leg__: true, leg_duration: N }.
    int cumSec = 0;
    final waypointStops = <_RideStop>[];
    for (final w in ride.waypoints) {
      if (w['__dest_leg__'] == true) continue;
      final addr = (w['address'] ?? '').toString();
      if (addr.isEmpty) continue;
      cumSec += int.tryParse('${w['leg_duration'] ?? 0}') ?? 0;
      waypointStops.add(_RideStop(
        address: addr,
        lat: double.tryParse('${w['lat'] ?? 0}') ?? 0,
        lng: double.tryParse('${w['lng'] ?? 0}') ?? 0,
        type: 'waypoint',
        secondsFromOrigin: cumSec,
      ));
    }
    // Destination's leg duration lives in the __dest_leg__ entry.
    final destLeg = ride.waypoints.firstWhere(
      (w) => w['__dest_leg__'] == true,
      orElse: () => <String, dynamic>{},
    );
    cumSec += int.tryParse('${destLeg['leg_duration'] ?? 0}') ?? 0;

    final stops = <_RideStop>[
      _RideStop(
          address: ride.fromAddress,
          lat: ride.fromLat,
          lng: ride.fromLng,
          type: 'origin'),
      ...waypointStops,
      _RideStop(
          address: ride.toAddress,
          lat: ride.toLat,
          lng: ride.toLng,
          type: 'destination',
          secondsFromOrigin: cumSec),
    ];
    _stops = stops;
    _boardingStop = stops.first;
    _alightingStop = stops.last;

    // If the user arrived from a partial-leg search result, pre-select the
    // stops they actually searched so the fare on this screen matches what
    // they saw on the result card. Match by exact address first (the search
    // API returns the ride's own stop address verbatim), then fall back to a
    // generous lat/lng proximity check for safety.
    _RideStop? matchStop(String? address, double? lat, double? lng) {
      if (address != null && address.isNotEmpty) {
        for (final s in stops) {
          if (s.address == address) return s;
        }
      }
      if (lat == null || lng == null) return null;
      _RideStop? best;
      double bestDist = double.infinity;
      for (final s in stops) {
        final dLat = s.lat - lat;
        final dLng = s.lng - lng;
        final d = dLat * dLat + dLng * dLng;
        if (d < bestDist) {
          bestDist = d;
          best = s;
        }
      }
      // ~0.05 deg ≈ 5 km — generous so float drift between
      // tbl_dosti_rides.waypoints JSON and the API's parseFloat round-trip
      // can't cause us to silently fall through.
      return bestDist < 0.0025 ? best : null;
    }
    final preBoard = matchStop(
        ride.searchedFromAddress, ride.searchedFromLat, ride.searchedFromLng);
    final preAlight = matchStop(
        ride.searchedToAddress, ride.searchedToLat, ride.searchedToLng);
    if (preBoard != null) _boardingStop = preBoard;
    if (preAlight != null && preAlight.address != _boardingStop?.address) {
      _alightingStop = preAlight;
    }
    debugPrint('🧭 [BookingInit] isPartialLeg=${ride.isPartialLeg} '
        'searchedFrom="${ride.searchedFromAddress}" '
        'searchedTo="${ride.searchedToAddress}" '
        'stops=${stops.map((s) => s.address.split(",").first).toList()} '
        'preBoard=${preBoard?.address.split(",").first} '
        'preAlight=${preAlight?.address.split(",").first} '
        'finalBoarding=${_boardingStop?.address.split(",").first} '
        'finalAlighting=${_alightingStop?.address.split(",").first}');
  }

  @override
  void dispose() {
    _detachLiveProgress();
    _razor.desposRazorPay();
    _offerCtrl.dispose();
    for (final c in _passengerNameCtrl) c.dispose();
    for (final c in _passengerPhoneCtrl) c.dispose();
    super.dispose();
  }

  void _syncPassengerControllers(int newSeats) {
    while (_passengerNameCtrl.length < newSeats) {
      _passengerNameCtrl.add(TextEditingController());
      _passengerPhoneCtrl.add(TextEditingController());
    }
  }

  // Max distance (meters) the door-pickup point can be from the ride's
  // route polyline before we warn the customer. Hard-coded for now;
  // can be promoted to a per-ride / per-driver setting later without
  // touching callers.
  static const int _kDoorPickupWarnMeters = 10000;

  Future<void> _openLocationPicker() async {
    final result = await Navigator.push<MapLocationResult>(
      context,
      MaterialPageRoute(
        builder: (_) => MapLocationPickerScreen(
          initialLat: _pickupLat,
          initialLng: _pickupLng,
          isPickup: true,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _pickupAddress = result.address;
        _pickupLat = result.latitude;
        _pickupLng = result.longitude;
      });
      // Check distance from the picked door-pickup spot to the driver's
      // route polyline. If too far, warn — the driver is unlikely to
      // detour that much for door pickup.
      _checkDoorPickupDistance(result.latitude, result.longitude);
    }
  }

  void _checkDoorPickupDistance(double lat, double lng) {
    // Gather every candidate point that represents the route. Polyline
    // vertices when available (best — dense sampling along the actual
    // road), plus the ride's stops as a guaranteed fallback so the check
    // still works when the polyline column is empty for legacy rides.
    final candidates = <List<double>>[];
    final enc = widget.ride.polyline;
    if (enc != null && enc.isNotEmpty) {
      candidates.addAll(_decodeRoutePolyline(enc));
    }
    for (final s in _stops) {
      candidates.add([s.lat, s.lng]);
    }
    if (candidates.isEmpty) {
      debugPrint('🚧 [DoorPickup] no route data — skipping warn check');
      return;
    }

    double bestM = double.infinity;
    for (final p in candidates) {
      final d = _haversineMeters(lat, lng, p[0], p[1]);
      if (d < bestM) bestM = d;
    }
    debugPrint('🚧 [DoorPickup] pickup=($lat,$lng) routePts=${candidates.length} '
        'minDistKm=${(bestM / 1000).toStringAsFixed(2)} '
        'thresholdKm=${_kDoorPickupWarnMeters / 1000} '
        'polylineLen=${enc?.length ?? 0}');
    if (bestM <= _kDoorPickupWarnMeters) return;

    final km = (bestM / 1000).toStringAsFixed(1);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded,
                color: Colors.orange.shade700, size: 22),
            const SizedBox(width: 8),
            const Text('Pickup is far from route',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ],
        ),
        content: Text(
          'Your location is $km km from the route. The driver may not accept door pickup.',
          style: const TextStyle(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  // Lightweight decoder — returns each vertex as [lat, lng]. Mirrors
  // the standard Google polyline format used elsewhere in the app.
  List<List<double>> _decodeRoutePolyline(String encoded) {
    final pts = <List<double>>[];
    int i = 0, lat = 0, lng = 0;
    while (i < encoded.length) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(i++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      lat += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(i++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      lng += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      pts.add([lat / 1e5, lng / 1e5]);
    }
    return pts;
  }

  Future<void> _showConfirmDialog() async {
    if (_boardingStop == null || _alightingStop == null) {
      _showError('Please select your boarding and alighting stops');
      return;
    }
    if (_boardingStop!.address == _alightingStop!.address) {
      _showError('Boarding and alighting stop cannot be the same');
      return;
    }
    if (_wantPickup) {
      if (_pickupAddress.trim().isEmpty) {
        _showError('Please enter your pickup location');
        return;
      }
      final amt = double.tryParse(_offerCtrl.text.trim()) ?? 0;
      if (amt <= 0) {
        _showError('Please enter an offer amount for pickup');
        return;
      }
    }

    final ride = widget.ride;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final textMuted = isDark ? Colors.white54 : Colors.grey.shade600;
    final offerAmt =
        _wantPickup ? (double.tryParse(_offerCtrl.text.trim()) ?? 0) : 0.0;
    final seatTotal = _effectivePricePerSeat * _seats;

    final passengerSummary = List.generate(_seats, (i) {
      final name = _passengerNameCtrl[i].text.trim();
      final phone = _passengerPhoneCtrl[i].text.trim();
      return name.isEmpty && phone.isEmpty
          ? 'Passenger ${i + 1}: Not specified'
          : 'Passenger ${i + 1}: ${name.isNotEmpty ? name : '—'}'
              '${phone.isNotEmpty ? ' · $phone' : ''}';
    });

    final border =
        isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFE8E8E8);

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                    child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2)),
                )),
                Text('Review Booking',
                    style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                        letterSpacing: -0.5)),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Column(children: [
                    Row(children: [
                      Icon(Icons.schedule_rounded, size: 16, color: textMuted),
                      const SizedBox(width: 8),
                      Text(
                          '${_formatDate(ride.departureDateTime)}  ·  ${_formatTime(ride.departureDateTime)}',
                          style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textPrimary)),
                    ]),
                    const SizedBox(height: 12),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(children: [
                            Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                    color: Color(0xFF34C759),
                                    shape: BoxShape.circle)),
                            Expanded(
                                child: Container(
                                    width: 1.5,
                                    margin:
                                        const EdgeInsets.symmetric(vertical: 4),
                                    color: Colors.grey.shade300)),
                            Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                    color: Color(0xFFFF3B30),
                                    shape: BoxShape.circle)),
                          ]),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Board at',
                                          style: TextStyle(
                                              fontFamily: AppFonts.fontFamily,
                                              fontSize: 11,
                                              color: textMuted,
                                              fontWeight: FontWeight.w500)),
                                      Text(_boardingStop?.address ?? '',
                                          style: TextStyle(
                                              fontFamily: AppFonts.fontFamily,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: textPrimary,
                                              height: 1.3)),
                                    ]),
                                const SizedBox(height: 12),
                                Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Alight at',
                                          style: TextStyle(
                                              fontFamily: AppFonts.fontFamily,
                                              fontSize: 11,
                                              color: textMuted,
                                              fontWeight: FontWeight.w500)),
                                      Text(_alightingStop?.address ?? '',
                                          style: TextStyle(
                                              fontFamily: AppFonts.fontFamily,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: textPrimary,
                                              height: 1.3)),
                                    ]),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.people_rounded, size: 16, color: textMuted),
                        const SizedBox(width: 8),
                        Text('$_seats seat${_seats > 1 ? 's' : ''}',
                            style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: textPrimary)),
                      ]),
                      const SizedBox(height: 8),
                      ...passengerSummary.map((s) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(s,
                                style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 13,
                                    color: textMuted,
                                    height: 1.4)),
                          )),
                    ],
                  ),
                ),
                if (_wantPickup && offerAmt > 0) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.amber.withOpacity(0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(Icons.hail_rounded,
                              size: 16, color: Colors.amber.shade700),
                          const SizedBox(width: 8),
                          Text('Door pickup: +₹${offerAmt.toStringAsFixed(0)}',
                              style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.amber.shade800)),
                        ]),
                        const SizedBox(height: 4),
                        Text('If declined, you\'ll board at the route stop',
                            style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 11,
                                color: textMuted)),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                        '$_seats × ₹${_effectivePricePerSeat.toStringAsFixed(0)}',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 14,
                            color: textMuted)),
                    Text('₹${seatTotal.toStringAsFixed(0)}',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 14,
                            color: textPrimary)),
                  ],
                ),
                if (offerAmt > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Pickup offer',
                          style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 14,
                              color: textMuted)),
                      Text('+₹${offerAmt.toStringAsFixed(0)}',
                          style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 14,
                              color: textPrimary)),
                    ],
                  ),
                ],
                Divider(height: 20, color: border),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: textPrimary)),
                    Text('₹${(seatTotal + offerAmt).toStringAsFixed(0)}',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: _kDostiOrange)),
                  ],
                ),
                if (_needsAdvancePayment) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _kDostiOrange.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: _kDostiOrange.withOpacity(0.25)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.credit_card_rounded,
                            color: _kDostiOrange, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Advance payable now',
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '₹${_advanceAmount.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: _kDostiOrange,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Balance ₹${(seatTotal + offerAmt - _advanceAmount).clamp(0, double.infinity).toStringAsFixed(0)} paid directly to driver',
                    style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 11,
                        color: textMuted),
                  ),
                ] else
                  Text('Paid directly to driver',
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 11,
                          color: textMuted)),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kDostiOrange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                        _needsAdvancePayment
                            ? 'Pay ₹${_advanceAmount.toStringAsFixed(0)} & Book'
                            : 'Confirm & Book',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontWeight: FontWeight.w700,
                            fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text('Go Back & Edit',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: textMuted)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed == true) {
      if (_needsAdvancePayment) {
        await _startAdvancePayment();
      } else {
        await _confirmBooking();
      }
    }
  }

  void _onRazorpaySuccess(PaymentSuccessResponse resp) {
    _payInFlight = false;
    final paymentId = resp.paymentId ?? '';
    if (paymentId.isEmpty) {
      _showError('Payment did not return an ID. Please try again.');
      return;
    }
    // Cache the advance payment id so a "Send New Request" force-rebook
    // (when the customer is booking a second leg on the same ride and the
    // backend's duplicate check kicks in) reuses the same paid advance
    // instead of charging Razorpay a second time.
    _lastAdvancePaymentId = paymentId;
    final forceNew = _forceNewBookingAfterPayment;
    _forceNewBookingAfterPayment = false;
    _confirmBooking(
      advancePaymentId: paymentId,
      forceNewBooking: forceNew,
    );
  }

  // Last successful Razorpay advance payment id for the current booking
  // session. Cleared on a fresh _startAdvancePayment() call (driver chose
  // to genuinely re-pay) and on _showSuccess() (booking finalised).
  String? _lastAdvancePaymentId;

  void _onRazorpayError(PaymentFailureResponse resp) {
    _payInFlight = false;
    _showError(resp.message?.isNotEmpty == true
        ? 'Payment failed: ${resp.message}'
        : 'Payment failed. Please try again.');
  }

  /// Launches Razorpay for the configured advance amount, then books the
  /// ride on success via [_onRazorpaySuccess].
  Future<void> _startAdvancePayment() async {
    if (_payInFlight) return;
    // A fresh advance-payment flow supersedes any previously-paid id.
    _lastAdvancePaymentId = null;
    final paymentCtl = Get.isRegistered<PaymentGetApiController>()
        ? Get.find<PaymentGetApiController>()
        : null;
    final paymentList = paymentCtl?.paymentgetwayapi?.paymentList;
    if (paymentList == null || paymentList.isEmpty) {
      _showError('Payment gateway not available. Please try again later.');
      return;
    }
    final razorpayEntry = paymentList.firstWhere(
      (p) => p.id == 1,
      orElse: () => paymentList.first,
    );
    final rawAttribute = razorpayEntry.attribute ?? '';
    final key = rawAttribute.contains(',')
        ? rawAttribute.split(',').first.trim()
        : rawAttribute.trim();
    if (key.isEmpty) {
      _showError('Razorpay key not configured.');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('userLogin');
    String phone = '';
    String name = 'Dosti Advance';
    String userId = '';
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        phone = '${decoded['phone'] ?? ''}';
        userId = '${decoded['id'] ?? ''}';
        final n = '${decoded['name'] ?? decoded['email'] ?? ''}';
        if (n.isNotEmpty) name = n;
      } catch (_) {}
    }

    // Mint a Razorpay order on the backend so we can pass both
    // `order_id` AND `customer_id` to checkout. Razorpay's RBI tokenization
    // rules require an order whenever customer_id is present — without it
    // saved-card flows fail with "customer-id validation failed".
    String? rzpOrderId;
    String? rzpCustomerId;
    String? rzpKeyFromOrder;
    if (userId.isNotEmpty) {
      try {
        final res = await ApiHandler.post(
          '${Config.baseurl}create_razorpay_order_simple',
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'uid': userId,
            'amount': _advanceAmount,
            'purpose': 'dosti_advance',
          }),
          context: null,
          showErrorSnackbar: false,
          timeout: const Duration(seconds: 8),
        );
        if (res.success && res.dataAsMap != null) {
          rzpOrderId =
              '${res.dataAsMap!['razorpay_order_id'] ?? ''}'.trim();
          rzpCustomerId =
              '${res.dataAsMap!['razorpay_customer_id'] ?? ''}'.trim();
          rzpKeyFromOrder =
              '${res.dataAsMap!['razorpay_key_id'] ?? ''}'.trim();
          if (rzpOrderId.isEmpty) rzpOrderId = null;
          if (rzpCustomerId.isEmpty) rzpCustomerId = null;
          if (rzpKeyFromOrder.isEmpty) rzpKeyFromOrder = null;
        }
      } catch (_) {}
    }

    _payInFlight = true;
    await _razor.openCheckout(
      // Prefer the key returned by the order endpoint — guarantees the
      // key matches the order's environment. Falls back to the
      // payment-list key when the order endpoint didn't return one.
      key: rzpKeyFromOrder ?? key,
      amount: _advanceAmount.toStringAsFixed(0),
      number: phone,
      razorOrderId: rzpOrderId ?? '',
      name: name,
      customerId: rzpCustomerId,
    );
  }

  Future<void> _confirmBooking({
    bool forceNewBooking = false,
    String? advancePaymentId,
  }) async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('userLogin');
      String userId = '';
      if (raw != null && raw.isNotEmpty) {
        try {
          userId = '${(jsonDecode(raw))['id'] ?? ''}';
        } catch (_) {}
      }

      final offerAmt =
          _wantPickup ? (double.tryParse(_offerCtrl.text.trim()) ?? 0) : 0.0;

      final passengers = List.generate(
          _seats,
          (i) => {
                'name': _passengerNameCtrl[i].text.trim(),
                'phone': _passengerPhoneCtrl[i].text.trim(),
              });

      final body = jsonEncode({
        'ride_id': widget.ride.id,
        'customer_id': userId,
        'seats': _seats,
        'passengers': passengers,
        if (forceNewBooking) 'force_new_booking': true,
        if (_boardingStop != null) ...{
          'boarding_address': _boardingStop!.address,
          'boarding_lat': _boardingStop!.lat,
          'boarding_lng': _boardingStop!.lng,
        },
        if (_alightingStop != null) ...{
          'alighting_address': _alightingStop!.address,
          'alighting_lat': _alightingStop!.lat,
          'alighting_lng': _alightingStop!.lng,
        },
        if (_wantPickup && _pickupAddress.isNotEmpty && offerAmt > 0) ...{
          'pickup_address': _pickupAddress,
          'pickup_lat': _pickupLat,
          'pickup_lng': _pickupLng,
          'pickup_offer_amount': offerAmt,
        },
        if (advancePaymentId != null && advancePaymentId.isNotEmpty) ...{
          'advance_amount': _advanceAmount,
          'advance_payment_id': advancePaymentId,
        },
      });

      final res = await ApiHandler.post(
        '${_dostiBase}book_ride',
        headers: {'Content-Type': 'application/json'},
        body: body,
        context: null,
        showErrorSnackbar: false,
        timeout: const Duration(seconds: 15),
      );

      if (!mounted) return;
      if (res.success && res.dataAsMap?['Result'] == true) {
        _showSuccess(_wantPickup && offerAmt > 0);
      } else {
        final msg = res.dataAsMap?['message'] as String? ?? res.message;
        if (msg == 'You already have a booking for this ride') {
          setState(() => _loading = false);
          _showAddSeatsDialog();
        } else {
          _showError(
              msg.isNotEmpty ? msg : 'Booking failed. Please try again.');
        }
      }
    } catch (e) {
      if (mounted) _showError('Connection error. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showAddSeatsDialog() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final textMuted = isDark ? Colors.white54 : Colors.grey.shade600;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.event_seat_rounded,
                    color: Colors.orange, size: 28),
              ),
              const SizedBox(height: 14),
              Text('Already Booked',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      color: textPrimary)),
              const SizedBox(height: 10),
              Text(
                'You already have a booking for this ride. Would you like to send a new separate request for $_seats seat${_seats > 1 ? 's' : ''}?',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 13,
                    color: textMuted,
                    height: 1.5),
              ),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textMuted,
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text('Cancel',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text('Send New Request',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontWeight: FontWeight.w700,
                            fontSize: 14)),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      // If the customer ALREADY paid an advance in this booking session
      // (the case the user hit: paid advance for leg A → backend rejected
      // with "already booked" because the duplicate-check fired → dialog
      // popped), reuse that same payment id for the force-rebook instead
      // of charging Razorpay a second time. The backend only checks that
      // advance_payment_id is present + amount matches, not that it's
      // never been seen before.
      if (_needsAdvancePayment && _lastAdvancePaymentId == null) {
        _forceNewBookingAfterPayment = true;
        await _startAdvancePayment();
      } else {
        await _confirmBooking(
          forceNewBooking: true,
          advancePaymentId: _lastAdvancePaymentId,
        );
      }
    }
  }

  bool _forceNewBookingAfterPayment = false;

  void _showSuccess(bool hasPickupOffer) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                  color: const Color(0xFF34C759).withOpacity(0.12),
                  shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF34C759), size: 40),
            ),
            const SizedBox(height: 16),
            Text('Booking Requested!',
                style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(
              hasPickupOffer
                  ? 'Your booking request has been sent. The driver will also see your pickup offer and respond separately.'
                  : 'Your booking request has been sent to the driver. You will be notified once they confirm.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 13,
                  color: Colors.grey.shade600,
                  height: 1.5),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _kDostiOrange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Done',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: TextStyle(fontFamily: AppFonts.fontFamily)),
      backgroundColor: Colors.red.shade600,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ));
  }

  // ── Open a single stop location in external maps app ─────────────────────

  void _openStopInMapsSheet(_RideStop stop) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final textMuted = isDark ? Colors.white54 : Colors.grey.shade500;

    final coord = '${stop.lat},${stop.lng}';
    final googleUrl = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$coord');
    final appleUrl = Uri.parse(
        'https://maps.apple.com/?q=$coord&z=15');

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.fromLTRB(
            20, 12, 20, MediaQuery.of(context).padding.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36, height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Text('Open Stop In',
                style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: textPrimary)),
            const SizedBox(height: 6),
            Text(stop.address,
                style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 12,
                    color: textMuted,
                    height: 1.4)),
            const SizedBox(height: 18),
            _mapsOption(
              icon: Icons.map_rounded,
              iconColor: const Color(0xFF4285F4),
              iconBg: const Color(0xFF4285F4).withOpacity(0.1),
              label: 'Google Maps',
              subtitle: 'Opens in Google Maps app',
              isDark: isDark,
              textPrimary: textPrimary,
              textMuted: textMuted,
              onTap: () async {
                Navigator.pop(context);
                if (!await launchUrl(googleUrl,
                    mode: LaunchMode.externalApplication)) {
                  if (mounted) _showError('Could not open Google Maps');
                }
              },
            ),
            const SizedBox(height: 10),
            _mapsOption(
              icon: Icons.explore_rounded,
              iconColor: const Color(0xFF34C759),
              iconBg: const Color(0xFF34C759).withOpacity(0.1),
              label: 'Apple Maps',
              subtitle: 'Opens in Apple Maps app',
              isDark: isDark,
              textPrimary: textPrimary,
              textMuted: textMuted,
              onTap: () async {
                Navigator.pop(context);
                if (!await launchUrl(appleUrl,
                    mode: LaunchMode.externalApplication)) {
                  if (mounted) _showError('Could not open Apple Maps');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── Open route in external maps app ──────────────────────────────────────

  void _openInMapsSheet(DostiRide ride) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final textMuted = isDark ? Colors.white54 : Colors.grey.shade500;

    // Build waypoint string for Google Maps (pipe-separated lat,lng)
    final waypointCoords = ride.waypoints
        .where((w) =>
            w['__dest_leg__'] != true && w['lat'] != null && w['lng'] != null)
        .map((w) => '${w['lat']},${w['lng']}')
        .join('|');

    final origin = '${ride.fromLat},${ride.fromLng}';
    final dest = '${ride.toLat},${ride.toLng}';

    final googleUrl = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=$origin'
      '&destination=$dest'
      '&travelmode=driving'
      '${waypointCoords.isNotEmpty ? '&waypoints=$waypointCoords' : ''}',
    );

    final appleUrl = Uri.parse(
      'https://maps.apple.com/?saddr=$origin&daddr=$dest&dirflg=d',
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.fromLTRB(
            20, 12, 20, MediaQuery.of(context).padding.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Text('Open Route In',
                style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: textPrimary)),
            const SizedBox(height: 6),
            // Route summary
            Text(
              '${ride.fromAddress.split(',').first.trim()}  →  ${ride.toAddress.split(',').first.trim()}',
              style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 12,
                  color: textMuted,
                  height: 1.4),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 18),

            // Google Maps
            _mapsOption(
              icon: Icons.map_rounded,
              iconColor: const Color(0xFF4285F4),
              iconBg: const Color(0xFF4285F4).withOpacity(0.1),
              label: 'Google Maps',
              subtitle: 'Opens in Google Maps app',
              isDark: isDark,
              textPrimary: textPrimary,
              textMuted: textMuted,
              onTap: () async {
                Navigator.pop(context);
                if (!await launchUrl(googleUrl,
                    mode: LaunchMode.externalApplication)) {
                  if (mounted) _showError('Could not open Google Maps');
                }
              },
            ),
            const SizedBox(height: 10),

            // Apple Maps (shown on all platforms — works on iOS, degrades gracefully)
            _mapsOption(
              icon: Icons.explore_rounded,
              iconColor: const Color(0xFF34C759),
              iconBg: const Color(0xFF34C759).withOpacity(0.1),
              label: 'Apple Maps',
              subtitle: 'Opens in Apple Maps app',
              isDark: isDark,
              textPrimary: textPrimary,
              textMuted: textMuted,
              onTap: () async {
                Navigator.pop(context);
                if (!await launchUrl(appleUrl,
                    mode: LaunchMode.externalApplication)) {
                  if (mounted) _showError('Could not open Apple Maps');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _mapsOption({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String label,
    required String subtitle,
    required bool isDark,
    required Color textPrimary,
    required Color textMuted,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color:
              isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF5F6FA),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.07)
                  : const Color(0xFFECECEC)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: textPrimary)),
                  Text(subtitle,
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 11,
                          color: textMuted)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: textMuted),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ride = widget.ride;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF121212) : const Color(0xFFF5F6FA);
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final textMuted = isDark ? Colors.white54 : Colors.grey.shade500;
    final border =
        isDark ? Colors.white.withOpacity(0.07) : const Color(0xFFECECEC);

    final vehicleName = ride.vehicle != null
        ? '${ride.vehicle!['make'] ?? ''} ${ride.vehicle!['model'] ?? ''}'
            .trim()
        : 'Vehicle';
    final plate = ride.vehicle?['plate_number'] as String? ?? '';
    final offerAmt =
        _wantPickup ? (double.tryParse(_offerCtrl.text.trim()) ?? 0) : 0.0;
    final seatTotal = _effectivePricePerSeat * _seats;
    final totalAmt = seatTotal + offerAmt;
    final hasSeats = _effectiveAvailableSeats >= _seats;

    return Scaffold(
      backgroundColor: bg,
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────
          _buildHeader(isDark, cardBg, textPrimary, textMuted, border),

          // ── Scrollable content ───────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Ride summary card ──────────────────────────────
                  _buildRideSummaryCard(
                      ride, isDark, cardBg, textPrimary, textMuted, border,
                      vehicleName: vehicleName, plate: plate),
                  const SizedBox(height: 12),

                  // ── Seat selector ─────────────────────────────────
                  _buildSeatSelector(
                      ride, isDark, cardBg, textPrimary, textMuted, border),
                  const SizedBox(height: 12),

                  // ── Boarding & alighting ──────────────────────────
                  _buildStopSelector(
                      isDark, cardBg, textPrimary, textMuted, border),
                  const SizedBox(height: 12),

                  // ── Passenger details ─────────────────────────────
                  _buildPassengerSection(
                      isDark, cardBg, textPrimary, textMuted, border),
                  const SizedBox(height: 12),

                  // ── Door pickup offer ─────────────────────────────
                  _buildPickupSection(
                      isDark, cardBg, textPrimary, textMuted, border),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),

          // ── Sticky bottom bar ────────────────────────────────────────
          _buildBottomBar(isDark, cardBg, textPrimary, textMuted, border,
              seatTotal: seatTotal,
              totalAmt: totalAmt,
              offerAmt: offerAmt,
              hasSeats: hasSeats),
        ],
      ),
    );
  }

  // ── Header ───────────────────────────────────────────────────────────────

  Widget _buildHeader(bool isDark, Color cardBg, Color textPrimary,
      Color textMuted, Color border) {
    return Container(
      color: cardBg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 3px orange accent strip
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back_rounded, color: textPrimary),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _kDostiOrange,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(Icons.people_alt_rounded,
                        color: Colors.white, size: 17),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Book a Seat',
                            style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: textPrimary,
                                letterSpacing: -0.4)),
                        Text('Dosti Carpooling',
                            style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 11,
                                color: textMuted)),
                      ],
                    ),
                  ),
                  // Seats-left badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _effectiveAvailableSeats > 0
                          ? const Color(0xFF34C759).withOpacity(0.1)
                          : Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$_effectiveAvailableSeats left',
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _effectiveAvailableSeats > 0
                              ? const Color(0xFF34C759)
                              : Colors.red),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
            ),
          ),
          Divider(
              height: 1,
              color: isDark ? Colors.white12 : const Color(0xFFEEEEEE)),
        ],
      ),
    );
  }

  // ── Ride summary card ──────────────────────────────────────────────────

  Widget _buildRideSummaryCard(DostiRide ride, bool isDark, Color cardBg,
      Color textPrimary, Color textMuted, Color border,
      {required String vehicleName, required String plate}) {
    return _card(
      cardBg: cardBg,
      border: border,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time + vehicle row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: _kDostiOrange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.schedule_rounded,
                    color: _kDostiOrange, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatTime(ride.departureDateTime),
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                          letterSpacing: -0.5),
                    ),
                    Text(_formatDate(ride.departureDateTime),
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 12,
                            color: textMuted)),
                  ],
                ),
              ),
              // Price badge
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${_effectivePricePerSeat.toStringAsFixed(0)}',
                    style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: _kDostiOrange),
                  ),
                  Text('per seat',
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 10,
                          color: textMuted)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
              height: 1,
              color: isDark ? Colors.white12 : const Color(0xFFF0F0F0)),
          const SizedBox(height: 14),

          // Route timeline
          _buildRouteTimeline(ride, textPrimary, textMuted, isDark),

          // Waypoints — hidden on partial-leg view because the customer's
          // alighting point is already the destination, and the "Continues to"
          // hint above already covers what's beyond.
          if (ride.waypoints.isNotEmpty && !_showPartial) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF007AFF).withOpacity(0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(children: [
                const Icon(Icons.alt_route_rounded,
                    size: 13, color: Color(0xFF007AFF)),
                const SizedBox(width: 6),
                Expanded(
                    child: Text(
                  'Via: ${ride.waypoints.map((w) => w['address'] as String? ?? '').where((a) => a.isNotEmpty).join(' → ')}',
                  style: const TextStyle(
                      fontSize: 11, color: Color(0xFF007AFF), height: 1.4),
                )),
              ]),
            ),
          ],

          const SizedBox(height: 14),
          Divider(
              height: 1,
              color: isDark ? Colors.white12 : const Color(0xFFF0F0F0)),
          const SizedBox(height: 12),

          // Vehicle row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.06)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.directions_car_filled_rounded,
                    size: 16, color: textMuted),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(vehicleName.isNotEmpty ? vehicleName : 'Vehicle',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: textPrimary)),
                    if (plate.isNotEmpty)
                      Text(plate,
                          style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 11,
                              color: textMuted)),
                  ],
                ),
              ),
              if ((ride.driver?['name'] as String? ?? '').isNotEmpty) ...[
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 16,
                  backgroundColor: _kDostiOrange.withOpacity(0.15),
                  backgroundImage:
                      (ride.driver?['image'] as String? ?? '').isNotEmpty
                          ? NetworkImage(
                              '${Config.imageurl}${ride.driver!['image']}')
                          : null,
                  child: (ride.driver?['image'] as String? ?? '').isEmpty
                      ? Text(
                          (ride.driver!['name'] as String)[0].toUpperCase(),
                          style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _kDostiOrange),
                        )
                      : null,
                ),
                const SizedBox(width: 7),
                Text(
                  (ride.driver!['name'] as String).split(' ').first,
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textPrimary),
                ),
              ],
            ],
          ),

          const SizedBox(height: 14),
          Divider(
              height: 1,
              color: isDark ? Colors.white12 : const Color(0xFFF0F0F0)),
          const SizedBox(height: 10),

          // View route in maps button
          GestureDetector(
            onTap: () => _openInMapsSheet(ride),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.map_outlined,
                    size: 15, color: const Color(0xFF007AFF)),
                const SizedBox(width: 6),
                Text(
                  'View full route in Maps',
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF007AFF),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded,
                    size: 16, color: Color(0xFF007AFF)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteTimeline(
      DostiRide ride, Color textPrimary, Color textMuted, bool isDark) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Dot + flexible line + dot
          Column(
            children: [
              Container(
                width: 11,
                height: 11,
                decoration: const BoxDecoration(
                    color: Color(0xFF34C759), shape: BoxShape.circle),
              ),
              Expanded(
                child: Container(
                  width: 1.5,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  color: isDark ? Colors.white24 : Colors.grey.shade300,
                ),
              ),
              Container(
                width: 11,
                height: 11,
                decoration: const BoxDecoration(
                    color: Color(0xFFFF3B30), shape: BoxShape.circle),
              ),
            ],
          ),
          const SizedBox(width: 12),
          // Addresses — fully shown, no truncation
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    _showPartial
                        ? ride.searchedFromAddress!
                        : ride.fromAddress,
                    style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                        height: 1.4)),
                const SizedBox(height: 12),
                Text(
                    _showPartial
                        ? ride.searchedToAddress!
                        : ride.toAddress,
                    style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                        height: 1.4)),
                // When booking only a partial leg, hint at where the ride
                // continues after the customer alights.
                if (_showPartial) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.arrow_downward_rounded,
                          size: 12, color: textMuted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Continues to ${ride.toAddress}',
                          style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                              color: textMuted,
                              height: 1.3),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Seat selector ──────────────────────────────────────────────────────

  Widget _buildSeatSelector(DostiRide ride, bool isDark, Color cardBg,
      Color textPrimary, Color textMuted, Color border) {
    return _card(
      cardBg: cardBg,
      border: border,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel('HOW MANY SEATS?', textMuted),
          const SizedBox(height: 14),
          Row(
            children: [
              // Minus button
              _roundIconBtn(
                icon: Icons.remove_rounded,
                enabled: _seats > 1,
                onTap: () {
                  if (_seats > 1) {
                    setState(() => _seats--);
                    _fetchLegQuote();
                  }
                },
                isDark: isDark,
                textMuted: textMuted,
              ),
              // Seat count display
              Expanded(
                child: Column(
                  children: [
                    Text('$_seats',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            color: textPrimary,
                            height: 1.0)),
                    Text('seat${_seats > 1 ? 's' : ''}',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 11,
                            color: textMuted)),
                  ],
                ),
              ),
              // Plus button — capped by the leg's free seats, not the
              // global ride.availableSeats counter (which can be 0 on a
              // ride that's still bookable on this specific leg).
              _roundIconBtn(
                icon: Icons.add_rounded,
                enabled: _seats < _effectiveAvailableSeats,
                onTap: () {
                  if (_seats < _effectiveAvailableSeats) {
                    setState(() {
                      _seats++;
                      _syncPassengerControllers(_seats);
                    });
                    _fetchLegQuote();
                  }
                },
                isDark: isDark,
                textMuted: textMuted,
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Seat dot indicators — left N slots represent the leg's free
          // seats; the rest are shown as taken (red).
          Wrap(
            spacing: 6,
            children: List.generate(ride.totalSeats, (i) {
              final isBooked = i >= _effectiveAvailableSeats;
              final isMine = i < _seats;
              Color dotColor;
              if (isBooked) {
                dotColor = Colors.red.withOpacity(0.35);
              } else if (isMine) {
                dotColor = _kDostiOrange;
              } else {
                dotColor = isDark
                    ? Colors.white.withOpacity(0.15)
                    : Colors.grey.shade200;
              }
              return Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: dotColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  isBooked ? Icons.block_rounded : Icons.person_rounded,
                  size: 14,
                  color: isBooked
                      ? Colors.red.shade300
                      : (isMine ? Colors.white : textMuted.withOpacity(0.5)),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Row(children: [
            _dotLegend(_kDostiOrange, 'Your seats', textMuted),
            const SizedBox(width: 14),
            _dotLegend(Colors.red.withOpacity(0.35), 'Taken', textMuted),
          ]),
        ],
      ),
    );
  }

  Widget _dotLegend(Color color, String label, Color textMuted) => Row(
        children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 10,
                  color: textMuted)),
        ],
      );

  Widget _roundIconBtn({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
    required bool isDark,
    required Color textMuted,
  }) =>
      GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: enabled
                ? _kDostiOrange.withOpacity(0.12)
                : (isDark
                    ? Colors.white.withOpacity(0.04)
                    : Colors.grey.shade100),
            shape: BoxShape.circle,
            border: Border.all(
              color:
                  enabled ? _kDostiOrange.withOpacity(0.3) : Colors.transparent,
            ),
          ),
          child: Icon(icon,
              size: 22,
              color: enabled ? _kDostiOrange : textMuted.withOpacity(0.4)),
        ),
      );

  // ── Stop selector ──────────────────────────────────────────────────────

  Widget _buildStopSelector(bool isDark, Color cardBg, Color textPrimary,
      Color textMuted, Color border) {
    final boardingConflict = _boardingStop != null &&
        _alightingStop != null &&
        _boardingStop!.address == _alightingStop!.address;

    return _card(
      cardBg: cardBg,
      border: border,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _kDostiOrange.withOpacity(0.10),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(Icons.place_rounded, color: _kDostiOrange, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your Stops',
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: textPrimary)),
                  Text('Where you board and exit',
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 11,
                          color: textMuted)),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 16),
          _sectionLabel('BOARDING STOP', textMuted),
          const SizedBox(height: 8),
          _StopSelector(
            stops: _stops,
            selected: _boardingStop,
            dotColor: const Color(0xFF34C759),
            isDark: isDark,
            textPrimary: textPrimary,
            textMuted: textMuted,
            departureDateTime: widget.ride.departureDateTime,
            excludeStop: _alightingStop,
            allStops: _stops,
            liveActive: _liveActive,
            liveDelaySeconds: _liveDelaySeconds,
            livePassedStopIdx: _livePassedStopIdx,
            onViewInMaps: _openStopInMapsSheet,
            onSelected: (s) {
              setState(() {
                _boardingStop = s;
                final bIdx = _stops.indexOf(s);
                final aIdx = _alightingStop != null
                    ? _stops.indexOf(_alightingStop!)
                    : -1;
                if (aIdx <= bIdx) {
                  _alightingStop =
                      _stops.length > bIdx + 1 ? _stops[bIdx + 1] : null;
                }
              });
              _fetchLegQuote();
            },
          ),
          const SizedBox(height: 16),
          _sectionLabel('ALIGHTING STOP', textMuted),
          const SizedBox(height: 8),
          _StopSelector(
            stops: _stops,
            selected: _alightingStop,
            dotColor: Colors.red,
            isDark: isDark,
            textPrimary: textPrimary,
            textMuted: textMuted,
            departureDateTime: widget.ride.departureDateTime,
            excludeStop: _boardingStop,
            filterAfter: _boardingStop,
            allStops: _stops,
            liveActive: _liveActive,
            liveDelaySeconds: _liveDelaySeconds,
            livePassedStopIdx: _livePassedStopIdx,
            onViewInMaps: _openStopInMapsSheet,
            onSelected: (s) {
              setState(() => _alightingStop = s);
              _fetchLegQuote();
            },
          ),
          if (boardingConflict) ...[
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.warning_amber_rounded,
                  size: 13, color: Colors.orange),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Boarding and alighting stop cannot be the same',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 11,
                      color: Colors.orange),
                ),
              ),
            ]),
          ],

          // View stops in maps — only when both are selected and valid
          if (_boardingStop != null &&
              _alightingStop != null &&
              !boardingConflict) ...[
            const SizedBox(height: 14),
            Divider(
                height: 1,
                color: isDark ? Colors.white12 : const Color(0xFFF0F0F0)),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                final b = _boardingStop!;
                final a = _alightingStop!;
                // Build a synthetic ride-like object with just the two selected stops
                final fakeRide = DostiRide(
                  id: widget.ride.id,
                  fromAddress: b.address,
                  fromLat: b.lat,
                  fromLng: b.lng,
                  toAddress: a.address,
                  toLat: a.lat,
                  toLng: a.lng,
                  departureDateTime: widget.ride.departureDateTime,
                  totalSeats: widget.ride.totalSeats,
                  bookedSeats: widget.ride.bookedSeats,
                  pricePerSeat: widget.ride.pricePerSeat,
                  distanceText: widget.ride.distanceText,
                  durationText: widget.ride.durationText,
                  autoApprove: widget.ride.autoApprove,
                  waypoints: const [],
                  matchType: widget.ride.matchType,
                );
                _openInMapsSheet(fakeRide);
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.map_outlined, size: 14, color: const Color(0xFF007AFF)),
                  const SizedBox(width: 6),
                  Text(
                    'View your stops in Maps',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF007AFF),
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Icon(Icons.chevron_right_rounded,
                      size: 15, color: Color(0xFF007AFF)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Passenger section ──────────────────────────────────────────────────

  Widget _buildPassengerSection(bool isDark, Color cardBg, Color textPrimary,
      Color textMuted, Color border) {
    return _card(
      cardBg: cardBg,
      border: border,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _kDostiOrange.withOpacity(0.10),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(Icons.people_rounded, color: _kDostiOrange, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Passenger Details',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: textPrimary)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: textMuted.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('Optional',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 10,
                      color: textMuted)),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
            'Add details for each passenger — helpful if booking for others',
            style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 11,
                color: textMuted,
                height: 1.4),
          ),
          const SizedBox(height: 14),
          ...List.generate(
              _seats,
              (i) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_seats > 1)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Row(children: [
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                  color: _kDostiOrange.withOpacity(0.12),
                                  shape: BoxShape.circle),
                              child: Center(
                                child: Text('${i + 1}',
                                    style: TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: _kDostiOrange)),
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text('Passenger ${i + 1}',
                                style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary)),
                          ]),
                        ),
                      Row(children: [
                        Expanded(
                          child: _inputField(
                            controller: _passengerNameCtrl[i],
                            hint: 'Name',
                            icon: Icons.person_outline_rounded,
                            isDark: isDark,
                            textPrimary: textPrimary,
                            textMuted: textMuted,
                            inputType: TextInputType.name,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _inputField(
                            controller: _passengerPhoneCtrl[i],
                            hint: 'Phone',
                            icon: Icons.phone_outlined,
                            isDark: isDark,
                            textPrimary: textPrimary,
                            textMuted: textMuted,
                            inputType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                          ),
                        ),
                      ]),
                      if (i < _seats - 1) const SizedBox(height: 10),
                    ],
                  )),
        ],
      ),
    );
  }

  // ── Pickup offer section ────────────────────────────────────────────────

  Widget _buildPickupSection(bool isDark, Color cardBg, Color textPrimary,
      Color textMuted, Color border) {
    return _card(
      cardBg: cardBg,
      border: border,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF007AFF).withOpacity(0.1),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.hail_rounded,
                  color: Color(0xFF007AFF), size: 17),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Request Door Pickup',
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: textPrimary)),
                  Text('Offer extra to get picked up at your location',
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 11,
                          color: textMuted,
                          height: 1.3)),
                ])),
            Switch.adaptive(
              value: _wantPickup,
              onChanged: (v) => setState(() {
                _wantPickup = v;
                if (!v) {
                  _offerCtrl.clear();
                  _pickupAddress = '';
                  _pickupLat = null;
                  _pickupLng = null;
                }
              }),
              activeColor: const Color(0xFF007AFF),
            ),
          ]),
          if (_wantPickup) ...[
            const SizedBox(height: 14),
            Divider(
                height: 1,
                color: isDark ? Colors.white12 : Colors.grey.shade200),
            const SizedBox(height: 14),
            _sectionLabel('YOUR PICKUP LOCATION', textMuted),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _openLocationPicker,
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.05)
                      : const Color(0xFFF5F6FA),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: isDark ? Colors.white12 : Colors.grey.shade200),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                child: Row(children: [
                  const Icon(Icons.my_location_rounded,
                      size: 16, color: Color(0xFF007AFF)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _pickupAddress.isNotEmpty
                          ? _pickupAddress
                          : 'Tap to select pickup location…',
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 13,
                          color: _pickupAddress.isNotEmpty
                              ? textPrimary
                              : textMuted),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18, color: textMuted),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            _sectionLabel('EXTRA OFFER AMOUNT (₹)', textMuted),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withOpacity(0.05)
                    : const Color(0xFFF5F6FA),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: isDark ? Colors.white12 : Colors.grey.shade200),
              ),
              child: Row(children: [
                Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: Text('₹',
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: _kDostiOrange)),
                ),
                Expanded(
                  child: TextField(
                    controller: _offerCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: textPrimary),
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 20,
                          color: textMuted),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 12),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [100, 150, 200, 300]
                  .map((amt) => GestureDetector(
                        onTap: () => setState(() => _offerCtrl.text = '$amt'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: (_offerCtrl.text == '$amt')
                                ? const Color(0xFF007AFF).withOpacity(0.12)
                                : (isDark
                                    ? Colors.white.withOpacity(0.06)
                                    : Colors.grey.shade100),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: (_offerCtrl.text == '$amt')
                                  ? const Color(0xFF007AFF).withOpacity(0.4)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Text('₹$amt',
                              style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: (_offerCtrl.text == '$amt')
                                      ? const Color(0xFF007AFF)
                                      : textMuted)),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF007AFF).withOpacity(0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.info_outline_rounded,
                    size: 14, color: Color(0xFF007AFF)),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(
                  'Driver can accept or decline. If declined, you board at the scheduled stop. Full amount goes to the driver.',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 11,
                      color: const Color(0xFF007AFF),
                      height: 1.4),
                )),
              ]),
            ),
          ],
        ],
      ),
    );
  }

  // ── Sticky bottom bar ────────────────────────────────────────────────────

  Widget _buildBottomBar(bool isDark, Color cardBg, Color textPrimary,
      Color textMuted, Color border,
      {required double seatTotal,
      required double totalAmt,
      required double offerAmt,
      required bool hasSeats}) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        border: Border(
            top: BorderSide(
                color: isDark ? Colors.white12 : const Color(0xFFEEEEEE))),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                    color: Colors.black.withOpacity(0.07),
                    blurRadius: 16,
                    offset: const Offset(0, -4))
              ],
      ),
      padding: EdgeInsets.fromLTRB(
          16, 14, 16, MediaQuery.of(context).padding.bottom + 14),
      child: Row(
        children: [
          // Fare summary
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '₹${totalAmt.toStringAsFixed(0)}',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: _kDostiOrange,
                      letterSpacing: -0.5),
                ),
                Text(
                  '$_seats seat${_seats > 1 ? 's' : ''} × ₹${_effectivePricePerSeat.toStringAsFixed(0)}'
                  '${offerAmt > 0 ? ' + ₹${offerAmt.toStringAsFixed(0)} pickup' : ''}',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 11,
                      color: textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Confirm button
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: (_loading || !hasSeats) ? null : _showConfirmDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: _kDostiOrange,
                disabledBackgroundColor: _kDostiOrange.withOpacity(0.35),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5))
                  : Text(
                      hasSeats ? 'Review & Book' : 'No Seats',
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontWeight: FontWeight.w700,
                          fontSize: 15),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Widget _card(
      {required Color cardBg,
      required Color border,
      required bool isDark,
      required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2))
              ],
      ),
      child: child,
    );
  }

  Widget _sectionLabel(String text, Color textMuted) => Text(
        text,
        style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: textMuted,
            letterSpacing: 0.8),
      );

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required bool isDark,
    required Color textPrimary,
    required Color textMuted,
    TextInputType inputType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) =>
      Container(
        decoration: BoxDecoration(
          color:
              isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF5F6FA),
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: isDark ? Colors.white12 : Colors.grey.shade200),
        ),
        child: Row(children: [
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Icon(icon, size: 14, color: textMuted),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: inputType,
              inputFormatters: inputFormatters,
              style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 13,
                  color: textPrimary),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 13,
                    color: textMuted),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
              ),
            ),
          ),
          // Trailing X — appears only when the field has text. Listens
          // directly to the controller so it shows/hides without needing
          // the parent to setState on every keystroke.
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, __) => v.text.isEmpty
                ? const SizedBox.shrink()
                : GestureDetector(
                    onTap: controller.clear,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(Icons.close_rounded,
                          size: 15, color: textMuted),
                    ),
                  ),
          ),
        ]),
      );

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      return '$h:${dt.minute.toString().padLeft(2, '0')} ${dt.hour < 12 ? 'AM' : 'PM'}';
    } catch (_) {
      return iso;
    }
  }

  String _formatDate(String iso) {
    try {
      return DateFormat('EEE, d MMM yyyy')
          .format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return '';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stop selector widget — shows ride stops as tappable chips
// ─────────────────────────────────────────────────────────────────────────────

class _StopSelector extends StatelessWidget {
  final List<_RideStop> stops;
  final _RideStop? selected;
  final Color dotColor;
  final bool isDark;
  final Color textPrimary;
  final Color textMuted;
  final _RideStop? excludeStop;
  final _RideStop? filterAfter;
  final List<_RideStop>? allStops;
  final void Function(_RideStop) onSelected;
  final void Function(_RideStop)? onViewInMaps;
  /// Ride's planned departure (ISO string). When provided, each row
  /// renders an ETA pill = departure + stop.secondsFromOrigin.
  final String? departureDateTime;
  /// Phase 2 — live tracking state. When liveActive is true, each pill
  /// shifts by liveDelaySeconds and rows at or before livePassedStopIdx
  /// (indexed into allStops/stops) render as "Arrived" grey.
  final bool liveActive;
  final int liveDelaySeconds;
  final int livePassedStopIdx;

  const _StopSelector({
    required this.stops,
    required this.selected,
    required this.dotColor,
    required this.isDark,
    required this.textPrimary,
    required this.textMuted,
    required this.onSelected,
    this.departureDateTime,
    this.excludeStop,
    this.filterAfter,
    this.allStops,
    this.onViewInMaps,
    this.liveActive = false,
    this.liveDelaySeconds = 0,
    this.livePassedStopIdx = -1,
  });

  @override
  Widget build(BuildContext context) {
    final base = allStops ?? stops;
    final afterIdx = filterAfter != null ? base.indexOf(filterAfter!) : -1;
    final visible = stops.where((s) {
      if (excludeStop != null && s.address == excludeStop!.address)
        return false;
      if (afterIdx >= 0 && base.indexOf(s) <= afterIdx) return false;
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: visible
          .map((stop) {
            final isSelected = selected?.address == stop.address;
            final label = stop.address;
            return GestureDetector(
              onTap: () => onSelected(stop),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? dotColor.withOpacity(0.12)
                      : (isDark
                          ? Colors.white.withOpacity(0.05)
                          : Colors.grey.shade100),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? dotColor : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color:
                            isSelected ? dotColor : textMuted.withOpacity(0.4),
                        shape:
                            stop.type == 'origin' || stop.type == 'destination'
                                ? BoxShape.circle
                                : BoxShape.rectangle,
                        borderRadius: stop.type == 'waypoint'
                            ? BorderRadius.circular(2)
                            : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? dotColor : textMuted,
                          height: 1.35,
                        ),
                      ),
                    ),
                    if (departureDateTime != null) ...[
                      const SizedBox(width: 6),
                      Builder(builder: (_) {
                        // Look up the stop's index in the canonical ride
                        // ordering (allStops if provided, otherwise stops)
                        // so the "passed" check works regardless of which
                        // entries this selector chose to hide via
                        // excludeStop/filterAfter.
                        final orderedSrc = allStops ?? stops;
                        final origIdx = orderedSrc.indexOf(stop);
                        final passed =
                            liveActive && origIdx >= 0 && origIdx <= livePassedStopIdx;
                        return _StopEtaPill(
                          departureIso: departureDateTime!,
                          secondsFromOrigin: stop.secondsFromOrigin,
                          accent: isSelected ? dotColor : textMuted,
                          liveActive: liveActive,
                          isPassed: passed,
                          liveDelaySeconds: liveDelaySeconds,
                        );
                      }),
                    ],
                    if (onViewInMaps != null) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => onViewInMaps!(stop),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF007AFF).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.map_outlined,
                              size: 13, color: Color(0xFF007AFF)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          })
          .toList()
          .expand((w) => [w, const SizedBox(height: 8)])
          .toList()
        ..removeLast(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Small ETA pill rendered next to each stop name.
// Computes arrival = departure_datetime + secondsFromOrigin, formats as
// "6:43 PM". Lightweight — no live updates here; the live tracking layer
// (Phase 2) will subscribe to driver location and rebuild this with a
// recomputed arrival.
// ─────────────────────────────────────────────────────────────────────────────
class _StopEtaPill extends StatelessWidget {
  final String departureIso;
  final int secondsFromOrigin;
  final Color accent;
  // Phase 2 — when liveActive is true the pill shifts the planned ETA by
  // liveDelaySeconds (signed). isPassed flips the pill to a grey "Arrived"
  // chip. Both default to off so pre-ride screens still render the simple
  // planned ETA from Phase 1.
  final bool liveActive;
  final bool isPassed;
  final int liveDelaySeconds;

  const _StopEtaPill({
    required this.departureIso,
    required this.secondsFromOrigin,
    required this.accent,
    this.liveActive = false,
    this.isPassed = false,
    this.liveDelaySeconds = 0,
  });

  @override
  Widget build(BuildContext context) {
    if (isPassed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.18),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_rounded, size: 11, color: Colors.grey.shade700),
            const SizedBox(width: 3),
            Text(
              'Arrived',
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      );
    }

    DateTime? dep;
    try {
      dep = DateTime.parse(departureIso).toLocal();
    } catch (_) {
      return const SizedBox.shrink();
    }
    final eta = dep
        .add(Duration(seconds: secondsFromOrigin))
        .add(Duration(seconds: liveActive ? liveDelaySeconds : 0));
    final h12 = eta.hour % 12 == 0 ? 12 : eta.hour % 12;
    final m = eta.minute.toString().padLeft(2, '0');
    final ampm = eta.hour < 12 ? 'AM' : 'PM';
    final label = '$h12:$m $ampm';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.10),
        borderRadius: BorderRadius.circular(8),
        // Subtle live-mode hint: thin border in accent when we have live
        // data, so the user can tell the planned ETA is being adjusted.
        border: liveActive
            ? Border.all(color: accent.withOpacity(0.45), width: 0.8)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (liveActive) ...[
            Icon(Icons.radio_button_checked, size: 9, color: accent),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}
