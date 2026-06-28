import 'dart:developer' as dev;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:poolpal/app_screen/dosti/dosti_live_track_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/app_fonts.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DostiActiveBanner — shown above the bottom nav when there is an active dosti
// ride. Populated by the dosti_ride_started socket event stored in
// DostiActiveRideState, a simple ChangeNotifier.
// ─────────────────────────────────────────────────────────────────────────────

class DostiActiveRideState extends ChangeNotifier {
  static final DostiActiveRideState _i = DostiActiveRideState._();
  factory DostiActiveRideState() => _i;
  DostiActiveRideState._();

  Map<String, dynamic>? _ride;
  Map<String, dynamic>? get ride => _ride;
  bool get hasActiveRide => _ride != null;

  /// Set by DostiLiveTrackScreen while it is the current route so the
  /// dosti_ride_started socket listener doesn't push a duplicate copy.
  bool liveScreenOpen = false;

  void setRide(Map<String, dynamic> data) {
    _ride = data;
    notifyListeners();
  }

  void clearRide() {
    _ride = null;
    notifyListeners();
  }
}

class DostiActiveBanner extends StatelessWidget {
  const DostiActiveBanner({super.key});

  static const _orange = Color(0xFFF47024);

  static Widget _driverAvatar(String name) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.25),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'D',
        style: const TextStyle(
          fontFamily: AppFonts.fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: DostiActiveRideState(),
      builder: (context, _) {
        final state = DostiActiveRideState();
        if (!state.hasActiveRide) return const SizedBox.shrink();

        final ride = state.ride!;
        final driverName  = ride['driver_name']?.toString() ?? 'Driver';
        final driverPhoto = ride['driver_photo']?.toString() ?? '';
        final otp         = ride['otp']?.toString() ?? '----';
        final vehicle     = ride['vehicle']?.toString() ?? '';
        final driverLat   = double.tryParse('${ride['driver_lat'] ?? ride['pickup_lat'] ?? ''}');
        final driverLng   = double.tryParse('${ride['driver_lng'] ?? ride['pickup_lng'] ?? ''}');
        final staticMapUrl = (driverLat != null && driverLng != null)
            ? 'https://maps.googleapis.com/maps/api/staticmap'
              '?center=$driverLat,$driverLng'
              '&zoom=14&size=80x80&scale=2'
              '&markers=color:orange%7C$driverLat,$driverLng'
              '&key=${Config.mapkey}'
            : null;

        return GestureDetector(
          onTap: () {
            dev.log('map image ${ride['map_img']?.toString()??'no map image'}');
        dev.log('ride details :${ride.toString()}');  

            // Use customer's boarding/alighting points (not ride origin/dest)
            final pLat = double.tryParse('${ride['boarding_lat'] ?? ride['pickup_lat'] ?? ''}');
            final pLng = double.tryParse('${ride['boarding_lng'] ?? ride['pickup_lng'] ?? ''}');
            final dLat = double.tryParse('${ride['alighting_lat'] ?? ride['drop_lat'] ?? ''}');
            final dLng = double.tryParse('${ride['alighting_lng'] ?? ride['drop_lng'] ?? ''}');
            final pAddr = (ride['boarding_address'] ?? ride['pickup_address'])?.toString() ?? '';
            final dAddr = (ride['alighting_address'] ?? ride['drop_address'])?.toString() ?? '';

            final coPickups = (ride['co_passenger_pickups'] as List? ?? [])
                .whereType<Map>()
                .map((w) {
                  final lat = double.tryParse('${w['lat'] ?? ''}');
                  final lng = double.tryParse('${w['lng'] ?? ''}');
                  if (lat == null || lng == null) return null;
                  return LatLng(lat, lng);
                })
                .whereType<LatLng>()
                .toList();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DostiLiveTrackScreen(
                  rideId        : int.tryParse(ride['ride_id']?.toString() ?? '0') ?? 0,
                  bookingId     : int.tryParse(ride['booking_id']?.toString() ?? '0') ?? 0,
                  customerId    : int.tryParse(ride['customer_id']?.toString() ?? '0') ?? 0,
                  driverName    : driverName,
                  driverPhone   : ride['driver_phone']?.toString() ?? '',
                  driverPhoto   : ride['driver_photo']?.toString() ?? '',
                  vehicleImageUrl: (ride['map_img'] )?.toString() ?? '',
                  vehicleTypeName: ride['vehicle_type_name']?.toString() ?? '',
                  vehicle       : vehicle,
                  otp           : otp,
                  pickupLat     : pLat,
                  pickupLng     : pLng,
                  dropLat       : dLat,
                  dropLng       : dLng,
                  pickupAddress : pAddr,
                  dropAddress   : dAddr,
                  waypoints     : coPickups,
                ),
              ),
            ).then((_) {
              // Refresh home: clear active ride banner so home reloads
              DostiActiveRideState().clearRide();
            });
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _orange,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: _orange.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4)),
              ],
            ),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: staticMapUrl != null
                    ? Image.network(
                        staticMapUrl,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _driverAvatar(driverName),
                      )
                    : driverPhoto.isNotEmpty
                        ? Image.network(
                            Config.fullImageUrl(driverPhoto),
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _driverAvatar(driverName),
                          )
                        : _driverAvatar(driverName),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Dosti Ride Active — $driverName',
                  style: const TextStyle(fontFamily: AppFonts.fontFamily,
                    fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(vehicle.isNotEmpty ? vehicle : 'Tap to track',
                  style: TextStyle(fontFamily: AppFonts.fontFamily,
                    fontSize: 11, color: Colors.white.withOpacity(0.8))),
              ])),
              // OTP chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('OTP: $otp',
                  style: const TextStyle(fontFamily: AppFonts.fontFamily,
                    fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 18),
            ]),
          ),
        );
      },
    );
  }
}
