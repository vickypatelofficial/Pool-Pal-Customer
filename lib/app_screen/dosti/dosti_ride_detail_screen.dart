// ignore_for_file: avoid_print
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:poolpal/app_screen/dosti/dosti_booking_screen.dart';
import 'package:poolpal/app_screen/dosti/dosti_search_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

const Color _kDostiOrange = Color(0xFFF47024);

class DostiRideDetailScreen extends StatefulWidget {
  final DostiRide ride;

  const DostiRideDetailScreen({super.key, required this.ride});

  @override
  State<DostiRideDetailScreen> createState() => _DostiRideDetailScreenState();
}

class _DostiRideDetailScreenState extends State<DostiRideDetailScreen> {
  final Completer<GoogleMapController> _mapCtrl = Completer();
  final DraggableScrollableController _sheetCtrl =
      DraggableScrollableController();
  Map<PolylineId, Polyline> _polylines = {};
  Map<MarkerId, Marker> _markers = {};
  bool _mapReady = false;
  int _vehiclePhotoIndex = 0;

  // Two-layer polyline style matching home screen
  static const Color _outlineColor = Color(0xFF1557B0);
  static const Color _baseColor = Color(0xFF1A73E8);

  // ── Custom labeled marker icon (same as home screen) ────────
  Future<BitmapDescriptor> _buildLabeledMarker({
    required String label,
    required Color bubbleColor,
  }) async {
    const double dpr = 2.0;
    const double pinLogical = 8.0;
    const double maxLabelWidth = 80.0;
    const double fontSize = 8.5;
    const double paddingH = 5.0;
    const double paddingV = 3.0;
    const double radius = 4.0;
    const double tailH = 3.0;
    const double stemW = 1.5;
    const double stemH = 4.0;
    const Color textColor = Colors.white;

    final displayLabel =
        label.length > 22 ? '${label.substring(0, 20)}…' : label;

    final textPainter = TextPainter(
      text: TextSpan(
        text: displayLabel,
        style: const TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: textColor,
          letterSpacing: 0.1,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout(maxWidth: maxLabelWidth);

    final bubbleW = (textPainter.width + paddingH * 2)
        .clamp(52.0, maxLabelWidth + paddingH * 2);
    final bubbleH = textPainter.height + paddingV * 2;
    final totalLogW = bubbleW;
    final totalLogH = bubbleH + tailH + stemH + pinLogical;

    final W = (totalLogW * dpr).ceil();
    final H = (totalLogH * dpr).ceil();

    final recorder = ui.PictureRecorder();
    final canvas =
        Canvas(recorder, Rect.fromLTWH(0, 0, W.toDouble(), H.toDouble()));
    canvas.scale(dpr, dpr);

    // Shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(1.5, 2.0, bubbleW - 1.5, bubbleH),
          const Radius.circular(radius)),
      Paint()
        ..color = Colors.black.withOpacity(0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    // Bubble
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, bubbleW, bubbleH), const Radius.circular(radius)),
      Paint()..color = bubbleColor,
    );
    // Tail
    final cx = bubbleW / 2;
    canvas.drawPath(
      Path()
        ..moveTo(cx - 5, bubbleH)
        ..lineTo(cx + 5, bubbleH)
        ..lineTo(cx, bubbleH + tailH)
        ..close(),
      Paint()..color = bubbleColor,
    );
    // Stem
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - stemW / 2, bubbleH + tailH, stemW, stemH),
          const Radius.circular(1)),
      Paint()..color = bubbleColor.withOpacity(0.7),
    );
    // Pin
    final pinTop = bubbleH + tailH + stemH;
    final pinCY = pinTop + pinLogical / 2;
    final outerR = pinLogical / 2;
    canvas.drawCircle(
        Offset(cx, pinCY),
        outerR + 1,
        Paint()
          ..color = bubbleColor.withOpacity(0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    canvas.drawCircle(Offset(cx, pinCY), outerR, Paint()..color = Colors.white);
    canvas.drawCircle(
        Offset(cx, pinCY), outerR - 1.5, Paint()..color = bubbleColor);
    canvas.drawCircle(
        Offset(cx, pinCY), outerR * 0.42, Paint()..color = Colors.white);
    // Label
    textPainter.paint(
        canvas,
        Offset((bubbleW - textPainter.width) / 2,
            (bubbleH - textPainter.height) / 2));

    final picture = recorder.endRecording();
    final img = await picture.toImage(W, H);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(byteData!.buffer.asUint8List());
  }

  // ── Polyline decoder ────────────────────────────────────────
  List<LatLng> _decodePolyline(String encoded) {
    final pts = <LatLng>[];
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
      pts.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return pts;
  }

  // ── Time helpers ────────────────────────────────────────────
  DateTime? get _depDt {
    try {
      return DateTime.parse(widget.ride.departureDateTime).toLocal();
    } catch (_) {
      return null;
    }
  }

  String _fmt(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m ${dt.hour < 12 ? 'AM' : 'PM'}';
  }

  int _parseDurationSecs(String t) {
    int s = 0;
    final h = RegExp(r'(\d+)\s*h').firstMatch(t);
    final m = RegExp(r'(\d+)\s*m').firstMatch(t);
    if (h != null) s += int.parse(h.group(1)!) * 3600;
    if (m != null) s += int.parse(m.group(1)!) * 60;
    return s > 0 ? s : 3600;
  }

  // True when the customer arrived at this screen from a search that resolved
  // to a partial leg of the ride (e.g. searched Hyd→Nalgonda on a Hyd→Vij ride).
  // Drives the leg-prorated price, leg-duration, and "Continues to …" hint.
  bool get _showPartial =>
      widget.ride.isPartialLeg &&
      (widget.ride.searchedFromAddress?.isNotEmpty ?? false) &&
      (widget.ride.searchedToAddress?.isNotEmpty ?? false);

  double get _effectivePricePerSeat =>
      widget.ride.legPricePerSeat ?? widget.ride.pricePerSeat;

  int get _effectiveAvailableSeats =>
      widget.ride.freeSeatsOnLeg ?? widget.ride.availableSeats;

  String _displayDuration() {
    final r = widget.ride;
    // Prefer the searched leg's duration when partial-leg.
    if (_showPartial && (r.legDurationText?.isNotEmpty ?? false)) {
      return r.legDurationText!;
    }
    if (r.routeDurationS > 60) {
      final h = r.routeDurationS ~/ 3600;
      final m = (r.routeDurationS % 3600) ~/ 60;
      if (h > 0) return '$h hr${m > 0 ? ' $m min' : ''}';
      return '$m min';
    }
    return r.durationText;
  }

  List<(String addr, DateTime eta, String type, LatLng pos)> get _allStops {
    final dep = _depDt ?? DateTime.now();
    final r = widget.ride;

    final legDurs = <int>[
      ...r.waypoints.map((w) {
        final d = w['leg_duration'];
        return d is int ? d : (int.tryParse(d?.toString() ?? '') ?? 0);
      }),
      r.destLegDuration,
    ];

    final hasLegData = legDurs.any((d) => d > 0);
    final totalDur = r.routeDurationS > 0
        ? r.routeDurationS
        : (r.durationText.isNotEmpty
            ? _parseDurationSecs(r.durationText)
            : 3600);

    final stops = [
      (r.fromAddress, 'origin', LatLng(r.fromLat, r.fromLng)),
      ...r.waypoints.map((w) => (
            w['address'] as String? ?? '',
            'stop',
            LatLng(
              double.tryParse('${w['lat'] ?? ''}') ?? 0,
              double.tryParse('${w['lng'] ?? ''}') ?? 0,
            ),
          )),
      (r.toAddress, 'dest', LatLng(r.toLat, r.toLng)),
    ];
    final total = stops.length;

    final result = <(String, DateTime, String, LatLng)>[];
    var elapsed = 0;
    for (var i = 0; i < total; i++) {
      result.add((
        stops[i].$1,
        dep.add(Duration(seconds: elapsed)),
        stops[i].$2,
        stops[i].$3
      ));
      if (i < total - 1) {
        elapsed += hasLegData && i < legDurs.length
            ? legDurs[i]
            : totalDur ~/ (total - 1);
      }
    }
    return result;
  }

  @override
  void initState() {
    super.initState();
    _buildMapOverlays();
  }

  @override
  void dispose() {
    _sheetCtrl.dispose();
    super.dispose();
  }

  // Fetch ordered booking stops (boarding + alighting points) for this ride
  Future<List<Map<String, dynamic>>> _fetchRideWaypoints() async {
    try {
      final url =
          '${Config.imageurl}dosti/ride_waypoints?ride_id=${widget.ride.id}';
      print('🗺️ [RideWaypoints] fetching: $url');
      final resp =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      print('🗺️ [RideWaypoints] status=${resp.statusCode} body=${resp.body}');
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        if (data['Result'] == true) {
          final wps =
              List<Map<String, dynamic>>.from(data['waypoints'] as List? ?? []);
          print('🗺️ [RideWaypoints] got ${wps.length} waypoints');
          return wps;
        }
      }
    } catch (e) {
      print('🗺️ [RideWaypoints] error: $e');
    }
    return [];
  }

  Future<void> _buildMapOverlays() async {
    final r = widget.ride;
    final markers = <MarkerId, Marker>{};
    final polylines = <PolylineId, Polyline>{};

    // Origin marker
    if (r.fromLat != 0 || r.fromLng != 0) {
      final icon = await _buildLabeledMarker(
        label: r.fromAddress.split(',').first,
        bubbleColor: const Color(0xFF34C759),
      );
      markers[const MarkerId('origin')] = Marker(
        markerId: const MarkerId('origin'),
        position: LatLng(r.fromLat, r.fromLng),
        icon: icon,
        anchor: const Offset(0.5, 1.0),
        onTap: () => _zoomToMarker(LatLng(r.fromLat, r.fromLng)),
      );
    }
    // Destination marker
    if (r.toLat != 0 || r.toLng != 0) {
      final icon = await _buildLabeledMarker(
        label: r.toAddress.split(',').first,
        bubbleColor: const Color(0xFFFF3B30),
      );
      markers[const MarkerId('dest')] = Marker(
        markerId: const MarkerId('dest'),
        position: LatLng(r.toLat, r.toLng),
        icon: icon,
        anchor: const Offset(0.5, 1.0),
        onTap: () => _zoomToMarker(LatLng(r.toLat, r.toLng)),
      );
    }
    // Waypoint markers — skip __dest_leg__ entries; offset those that overlap origin/dest
    for (int i = 0; i < r.waypoints.length; i++) {
      final wp = r.waypoints[i];
      if (wp['__dest_leg__'] == true) continue;
      double lat = double.tryParse('${wp['lat'] ?? ''}') ?? 0;
      double lng = double.tryParse('${wp['lng'] ?? ''}') ?? 0;
      if (lat == 0 && lng == 0) continue;
      // When a waypoint sits on top of the origin or destination, nudge it so
      // both markers remain visible without overlapping.
      if (_nearlyEqual(lat, lng, r.fromLat, r.fromLng)) {
        lat -= 0.003; // shift slightly south of origin
      } else if (_nearlyEqual(lat, lng, r.toLat, r.toLng)) {
        lat += 0.003; // shift slightly north of destination
      }
      try {
        final label = (wp['address'] as String? ?? '').split(',').first.trim();
        final id = MarkerId('wp_$i');
        final icon = await _buildLabeledMarker(
          label: label.isNotEmpty ? label : 'Stop ${i + 1}',
          bubbleColor: const Color(0xFF007AFF),
        );
        final pos = LatLng(lat, lng);
        markers[id] = Marker(
          markerId: id,
          position: pos,
          icon: icon,
          anchor: const Offset(0.5, 1.0),
          zIndex: 1,
          onTap: () => _zoomToMarker(pos),
        );
      } catch (_) {}
    }

    // Build polyline via Routes API through ALL waypoints (pickups + drops)
    // in their stored order — same approach as the driver app.
    List<LatLng> pts = [];
    if (r.fromLat != 0 && r.toLat != 0) {
      // Fetch booking stops from backend (boarding + alighting for each confirmed booking)
      final bookingStops = await _fetchRideWaypoints();

      // Prefer booking stops; fall back to ride's own waypoints if none returned
      final allWps = bookingStops.isNotEmpty
          ? bookingStops
              .map((w) => (
                    double.tryParse('${w['lat'] ?? ''}') ?? 0.0,
                    double.tryParse('${w['lng'] ?? ''}') ?? 0.0,
                  ))
              .where((p) => p.$1 != 0 || p.$2 != 0)
              .toList()
          : r.waypoints
              .where((w) => w['__dest_leg__'] != true)
              .map((w) => (
                    double.tryParse('${w['lat'] ?? ''}') ?? 0.0,
                    double.tryParse('${w['lng'] ?? ''}') ?? 0.0,
                  ))
              .where((p) => p.$1 != 0 || p.$2 != 0)
              .toList();

      // Use standard Directions API — leg-by-leg through all stops in order
      final pp = PolylinePoints();
      final allPoints = [
        PointLatLng(r.fromLat, r.fromLng),
        ...allWps.map((p) => PointLatLng(p.$1, p.$2)),
        PointLatLng(r.toLat, r.toLng),
      ];
      print('🗺️ [Detail] Directions leg-by-leg: ${allPoints.length} points');
      try {
        for (int i = 0; i < allPoints.length - 1; i++) {
          final result = await pp.getRouteBetweenCoordinates(
            request: PolylineRequest(
              origin: allPoints[i],
              destination: allPoints[i + 1],
              mode: TravelMode.driving,
            ),
            googleApiKey: Config.mapkey,
          );
          if (result.points.isNotEmpty) {
            pts.addAll(result.points.map((p) => LatLng(p.latitude, p.longitude)));
          }
        }
        print('🗺️ [Detail] Directions gave ${pts.length} pts');
      } catch (e) {
        print('🗺️ [Detail] Directions error: $e');
      }

      // Fallback: stored encoded polyline
      if (pts.isEmpty && r.polyline != null && r.polyline!.isNotEmpty) {
        pts = _decodePolyline(r.polyline!);
        print('🗺️ [Detail] fallback stored polyline: ${pts.length} pts');
      }
    }

    // Two-layer polyline (outline + fill) matching home screen
    if (pts.isNotEmpty) {
      polylines[const PolylineId('poly_outline')] = Polyline(
        polylineId: const PolylineId('poly_outline'),
        points: pts,
        color: _outlineColor,
        width: 6,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
        zIndex: 0,
      );
      polylines[const PolylineId('poly_base')] = Polyline(
        polylineId: const PolylineId('poly_base'),
        points: pts,
        color: _baseColor,
        width: 3,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
        zIndex: 1,
      );
    }

    if (!mounted) return;
    setState(() {
      _markers = markers;
      _polylines = polylines;
    });
    // If map was already created before overlays finished, fit now
    _fitBounds();
  }

  void _fitBounds() async {
    if (!_mapReady) return;
    final r = widget.ride;
    if (r.fromLat == 0 && r.toLat == 0) return;
    final ctrl = await _mapCtrl.future;
    final lats = [
      r.fromLat,
      r.toLat,
      ...r.waypoints.map((w) => double.tryParse('${w['lat'] ?? ''}') ?? 0),
    ].where((v) => v != 0).toList();
    final lngs = [
      r.fromLng,
      r.toLng,
      ...r.waypoints.map((w) => double.tryParse('${w['lng'] ?? ''}') ?? 0),
    ].where((v) => v != 0).toList();
    if (lats.isEmpty || lngs.isEmpty) return;
    final sw = LatLng(lats.reduce((a, b) => a < b ? a : b),
        lngs.reduce((a, b) => a < b ? a : b));
    final ne = LatLng(lats.reduce((a, b) => a > b ? a : b),
        lngs.reduce((a, b) => a > b ? a : b));
    ctrl.animateCamera(CameraUpdate.newLatLngBounds(
        LatLngBounds(southwest: sw, northeast: ne), 60));
  }

  void _zoomToMarker(LatLng pos) async {
    final ctrl = await _mapCtrl.future;
    ctrl.animateCamera(CameraUpdate.newLatLngZoom(pos, 15));
    // Collapse sheet so the map is visible
    _sheetCtrl.animateTo(0.18,
        duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  }

  bool _nearlyEqual(double lat1, double lng1, double lat2, double lng2) {
    const threshold =
        0.0005; // ≈ 55 m — close enough to hide a duplicate marker
    return (lat1 - lat2).abs() < threshold && (lng1 - lng2).abs() < threshold;
  }

  String _fullUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '${Config.imageurl.replaceAll(RegExp(r'/$'), '')}/$path';
  }

  Future<void> _openInMaps() async {
    final r = widget.ride;
    final waypointCoords = r.waypoints
        .where((w) =>
            w['__dest_leg__'] != true && w['lat'] != null && w['lng'] != null)
        .map((w) => '${w['lat']},${w['lng']}')
        .join('|');
    final origin = '${r.fromLat},${r.fromLng}';
    final dest = '${r.toLat},${r.toLng}';
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=$origin'
      '&destination=$dest'
      '&travelmode=driving'
      '${waypointCoords.isNotEmpty ? '&waypoints=$waypointCoords' : ''}',
    );
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open Google Maps')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final textMuted = isDark ? Colors.white54 : Colors.grey.shade600;

    final ride = widget.ride;
    final dep = _depDt;
    final allStops = _allStops;
    // When the customer searched a partial leg, collapse the route timeline to
    // just the searched from→to (matched by closest lat/lng to the ride's
    // stops). The driver's actual destination beyond that is rendered as a
    // muted "Continues to …" hint below the timeline.
    final stops = _showPartial
        ? () {
            // Match by exact address first (search API returns the ride's
            // own stored stop address verbatim), then fall back to a
            // generous lat/lng radius so float-precision drift between the
            // ride's stored waypoints and the API's parseFloat round-trip
            // never causes the trim to silently fall through.
            int matchIdx(String? address, double? lat, double? lng) {
              if (address != null && address.isNotEmpty) {
                for (var i = 0; i < allStops.length; i++) {
                  if (allStops[i].$1 == address) return i;
                }
              }
              if (lat == null || lng == null) return -1;
              var best = -1;
              var bestDist = double.infinity;
              for (var i = 0; i < allStops.length; i++) {
                final p = allStops[i].$4;
                final dLat = p.latitude - lat;
                final dLng = p.longitude - lng;
                final d = dLat * dLat + dLng * dLng;
                if (d < bestDist) { bestDist = d; best = i; }
              }
              return bestDist < 0.0025 ? best : -1;
            }
            final bi = matchIdx(ride.searchedFromAddress,
                                ride.searchedFromLat, ride.searchedFromLng);
            final ai = matchIdx(ride.searchedToAddress,
                                ride.searchedToLat,   ride.searchedToLng);
            if (bi >= 0 && ai > bi) {
              // Keep the destination dot semantics: re-tag the alighting stop
              // as 'dest' so the existing _buildStop styling renders it as
              // the route's final marker.
              final list = allStops.sublist(bi, ai + 1);
              final last = list.last;
              list[list.length - 1] = (last.$1, last.$2, 'dest', last.$4);
              return list;
            }
            return allStops;
          }()
        : allStops;
    final hasSeats = _effectiveAvailableSeats > 0;

    final driverName = ride.driver?['name']?.toString() ?? '';
    final driverImage = _fullUrl(ride.driver?['image']?.toString());
    final driverRating =
        double.tryParse('${ride.driver?['rating'] ?? ''}') ?? 0;

    final vehicleName = ride.vehicle != null
        ? '${ride.vehicle!['make'] ?? ''} ${ride.vehicle!['model'] ?? ''}'
            .trim()
        : '';
    final vehicleColor = ride.vehicle?['color']?.toString() ?? '';
    final vehicleType = ride.vehicle?['type']?.toString() ?? '';
    final plate = ride.vehicle?['plate_number']?.toString() ?? '';
    final frontImage = _fullUrl(ride.vehicle?['front_image']?.toString());
    final sideImage = _fullUrl(ride.vehicle?['side_image']?.toString());
    final vehiclePhotos =
        [frontImage, sideImage].where((u) => u.isNotEmpty).toList();

    final mapCenter = ride.fromLat != 0
        ? LatLng(ride.fromLat, ride.fromLng)
        : const LatLng(17.385, 78.4867);

    return Scaffold(
      body: Stack(
        children: [
          // Full-screen map
          Positioned.fill(
            child: GoogleMap(
              initialCameraPosition:
                  CameraPosition(target: mapCenter, zoom: 11),
              padding: const EdgeInsets.only(bottom: 400, top: 100),
              markers: Set<Marker>.of(_markers.values),
              polylines: Set<Polyline>.of(_polylines.values),
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
              mapToolbarEnabled: false,
              scrollGesturesEnabled: true,
              zoomGesturesEnabled: true,
              rotateGesturesEnabled: true,
              tiltGesturesEnabled: false,
              gestureRecognizers: {
                Factory<OneSequenceGestureRecognizer>(
                    () => EagerGestureRecognizer()),
              },
              onMapCreated: (ctrl) {
                if (!_mapCtrl.isCompleted) _mapCtrl.complete(ctrl);
                setState(() => _mapReady = true);
                Future.delayed(const Duration(milliseconds: 300), _fitBounds);
              },
            ),
          ),
          // Back button
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 8,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    size: 16, color: Colors.white),
              ),
            ),
          ),
          // Open in Maps button — top right
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            right: 8,
            child: GestureDetector(
              onTap: _openInMaps,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.map_outlined, size: 14, color: Colors.white),
                    SizedBox(width: 5),
                    Text('Open in Maps',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                  ],
                ),
              ),
            ),
          ),
          // Draggable content sheet
          DraggableScrollableSheet(
            controller: _sheetCtrl,
            initialChildSize: 0.45,
            minChildSize: 0.18,
            maxChildSize: 0.88,
            builder: (_, scrollCtrl) {
              return Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                  boxShadow: const [
                    BoxShadow(
                        color: Colors.black26,
                        blurRadius: 20,
                        offset: Offset(0, -4))
                  ],
                ),
                child: ListView(
                  controller: scrollCtrl,
                  padding: EdgeInsets.fromLTRB(
                      16, 0, 16, MediaQuery.of(context).padding.bottom + 24),
                  children: [
                    // Drag handle
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    // ── Price + seats header ───────────────────────────
                    _sectionCard(
                      cardBg: cardBg,
                      isDark: isDark,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '₹${_effectivePricePerSeat.toStringAsFixed(0)}',
                                  style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      color: _kDostiOrange),
                                ),
                                Text('per seat',
                                    style: TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 12,
                                        color: textMuted)),
                              ],
                            ),
                          ),
                          // Seats pill
                          _infoPill(
                            Icons.event_seat_rounded,
                            '$_effectiveAvailableSeats of ${ride.totalSeats} seats free',
                            hasSeats ? const Color(0xFF34C759) : Colors.red,
                          ),
                          const SizedBox(width: 8),
                          // Approval pill
                          _infoPill(
                            ride.autoApprove
                                ? Icons.bolt_rounded
                                : Icons.hourglass_top_rounded,
                            ride.autoApprove ? 'Instant' : 'On Request',
                            ride.autoApprove
                                ? const Color(0xFF007AFF)
                                : const Color(0xFFFF9500),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // ── Departure ──────────────────────────────────────
                    _sectionCard(
                      cardBg: cardBg,
                      isDark: isDark,
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: _kDostiOrange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.schedule_rounded,
                                color: _kDostiOrange, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Departure',
                                    style: _labelStyle(textMuted)),
                                if (dep != null) ...[
                                  Text(
                                    DateFormat('EEE, d MMM yyyy').format(dep),
                                    style: TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: textPrimary),
                                  ),
                                  Text(
                                    _fmt(dep),
                                    style: TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: _kDostiOrange),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (_displayDuration().isNotEmpty) ...[
                            const Spacer(),
                            Text(_displayDuration(),
                                style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary)),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // ── Driver ─────────────────────────────────────────
                    if (driverName.isNotEmpty)
                      _sectionCard(
                        cardBg: cardBg,
                        isDark: isDark,
                        child: Row(
                          children: [
                            // Avatar
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _kDostiOrange.withOpacity(0.12),
                                border: Border.all(
                                    color: _kDostiOrange.withOpacity(0.3),
                                    width: 2),
                                image: driverImage.isNotEmpty
                                    ? DecorationImage(
                                        image: NetworkImage(driverImage),
                                        fit: BoxFit.cover,
                                        onError: (_, __) {},
                                      )
                                    : null,
                              ),
                              child: driverImage.isEmpty
                                  ? Icon(Icons.person_rounded,
                                      color: _kDostiOrange, size: 28)
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Driver', style: _labelStyle(textMuted)),
                                  Text(driverName,
                                      style: TextStyle(
                                          fontFamily: AppFonts.fontFamily,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: textPrimary)),
                                  if (driverRating > 0)
                                    Row(children: [
                                      const Icon(Icons.star_rounded,
                                          size: 14, color: Color(0xFFFFCC00)),
                                      const SizedBox(width: 4),
                                      Text(driverRating.toStringAsFixed(1),
                                          style: TextStyle(
                                              fontFamily: AppFonts.fontFamily,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: textMuted)),
                                    ]),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (driverName.isNotEmpty) const SizedBox(height: 10),

                    // ── Vehicle ────────────────────────────────────────
                    if (vehicleName.isNotEmpty || vehiclePhotos.isNotEmpty)
                      _sectionCard(
                        cardBg: cardBg,
                        isDark: isDark,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Vehicle', style: _labelStyle(textMuted)),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Vehicle photos carousel
                                if (vehiclePhotos.isNotEmpty)
                                  Column(
                                    children: [
                                      GestureDetector(
                                        onTap: () => setState(() =>
                                            _vehiclePhotoIndex =
                                                (_vehiclePhotoIndex + 1) %
                                                    vehiclePhotos.length),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: Image.network(
                                            vehiclePhotos[_vehiclePhotoIndex],
                                            width: 100,
                                            height: 72,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                Container(
                                              width: 100,
                                              height: 72,
                                              decoration: BoxDecoration(
                                                color: isDark
                                                    ? Colors.white
                                                        .withOpacity(0.06)
                                                    : Colors.grey.shade100,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                  Icons.directions_car_rounded,
                                                  color: Colors.grey.shade400,
                                                  size: 32),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (vehiclePhotos.length > 1)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 4),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: List.generate(
                                                vehiclePhotos.length,
                                                (i) => Container(
                                                      width: 5,
                                                      height: 5,
                                                      margin: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 2),
                                                      decoration: BoxDecoration(
                                                        color: i ==
                                                                _vehiclePhotoIndex
                                                            ? _kDostiOrange
                                                            : Colors
                                                                .grey.shade400,
                                                        shape: BoxShape.circle,
                                                      ),
                                                    )),
                                          ),
                                        ),
                                    ],
                                  ),
                                if (vehiclePhotos.isNotEmpty)
                                  const SizedBox(width: 12),
                                // Vehicle details
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (vehicleName.isNotEmpty)
                                        Text(vehicleName,
                                            style: TextStyle(
                                                fontFamily: AppFonts.fontFamily,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                                color: textPrimary)),
                                      if (vehicleType.isNotEmpty)
                                        Text(vehicleType,
                                            style: TextStyle(
                                                fontFamily: AppFonts.fontFamily,
                                                fontSize: 12,
                                                color: _kDostiOrange,
                                                fontWeight: FontWeight.w600)),
                                      const SizedBox(height: 6),
                                      if (vehicleColor.isNotEmpty)
                                        _detailRow(Icons.palette_outlined,
                                            vehicleColor, textMuted),
                                      if (plate.isNotEmpty)
                                        _detailRow(Icons.credit_card_rounded,
                                            plate, textMuted),
                                      _detailRow(
                                          Icons.event_seat_rounded,
                                          '${ride.totalSeats} total seats',
                                          textMuted),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    if (vehicleName.isNotEmpty || vehiclePhotos.isNotEmpty)
                      const SizedBox(height: 10),

                    // ── Stop-by-stop route ─────────────────────────────
                    _sectionCard(
                      cardBg: cardBg,
                      isDark: isDark,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text('Route', style: _labelStyle(textMuted)),
                              const Spacer(),
                              if (_displayDuration().isNotEmpty)
                                Text(
                                  _displayDuration(),
                                  style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: textMuted),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          ...List.generate(stops.length, (i) {
                            final (addr, eta, type, pos) = stops[i];
                            return _buildStop(
                              addr: addr,
                              eta: eta,
                              type: type,
                              pos: pos,
                              isLast: i == stops.length - 1,
                              isDark: isDark,
                              textPrimary: textPrimary,
                              textMuted: textMuted,
                            );
                          }),
                          if (_showPartial) ...[
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.only(left: 28),
                              child: Row(
                                children: [
                                  Icon(Icons.arrow_downward_rounded,
                                      size: 13, color: textMuted),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Continues to ${ride.toAddress}',
                                      style: TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 11,
                                        fontStyle: FontStyle.italic,
                                        color: textMuted,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── Book button ────────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: hasSeats
                            ? () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          DostiBookingScreen(ride: ride)),
                                )
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              hasSeats ? _kDostiOrange : Colors.grey.shade300,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              hasSeats
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.block_rounded,
                              size: 18,
                              color: hasSeats
                                  ? Colors.white
                                  : Colors.grey.shade600,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              hasSeats ? 'Book a Seat' : 'Fully Booked',
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: hasSeats
                                    ? Colors.white
                                    : Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Stop row ─────────────────────────────────────────────────
  Widget _buildStop({
    required String addr,
    required DateTime eta,
    required String type,
    required LatLng pos,
    required bool isLast,
    required bool isDark,
    required Color textPrimary,
    required Color textMuted,
  }) {
    final isOrigin = type == 'origin';
    final isDest = type == 'dest';
    final isStop = type == 'stop';
    final dotColor = isOrigin
        ? const Color(0xFF34C759)
        : isDest
            ? const Color(0xFFFF3B30)
            : const Color(0xFF007AFF);
    final short = addr.split(',').first.trim();
    final etaStr = _fmt(eta);

    return GestureDetector(
      onTap: () => _zoomToMarker(pos),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Time column
            SizedBox(
              width: 64,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(etaStr,
                      style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 12,
                          fontWeight: isOrigin || isDest
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isOrigin || isDest ? textPrimary : textMuted)),
                  if (!isLast)
                    Expanded(
                        child: Align(
                            alignment: Alignment.topCenter,
                            child: Container(
                                width: 1.5,
                                margin: const EdgeInsets.only(top: 4),
                                color: Colors.grey.shade300))),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Dot + line
            Column(
              children: [
                Container(
                  width: isStop ? 9 : 12,
                  height: isStop ? 9 : 12,
                  decoration: BoxDecoration(
                    color: isStop ? Colors.white : dotColor,
                    shape: BoxShape.circle,
                    border:
                        isStop ? Border.all(color: dotColor, width: 2) : null,
                    boxShadow: [
                      BoxShadow(
                          color: dotColor.withOpacity(0.35),
                          blurRadius: 5,
                          spreadRadius: 1)
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                      child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 2),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                dotColor.withOpacity(0.5),
                                Colors.grey.shade300
                              ],
                            ),
                          ))),
              ],
            ),
            const SizedBox(width: 12),
            // Label
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(short,
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: isOrigin || isDest ? 14 : 13,
                            fontWeight: isOrigin || isDest
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: textPrimary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    if (isStop)
                      Text('Via stop',
                          style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 10,
                              color: const Color(0xFF007AFF))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard(
      {required Color cardBg, required Widget child, required bool isDark}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.15 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: child,
    );
  }

  Widget _infoPill(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: color)),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, Color textMuted) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 13, color: textMuted),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 12,
                  color: textMuted)),
        ],
      ),
    );
  }

  TextStyle _labelStyle(Color textMuted) => TextStyle(
        fontFamily: AppFonts.fontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: textMuted,
      );
}
