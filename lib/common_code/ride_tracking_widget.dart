import 'dart:async';
import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:geolocator/geolocator.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:get/get.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/ride_complete_payment_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/ride_completed_popup.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/common_code/common_flow_screen.dart';

class RideTrackingWidget extends StatefulWidget {
  final String customerId;
  final String driverId;
  final String rideId;

  const RideTrackingWidget({
    super.key,
    required this.customerId,
    required this.driverId,
    required this.rideId,
  });

  @override
  State<RideTrackingWidget> createState() => _RideTrackingWidgetState();
}

class _RideTrackingWidgetState extends State<RideTrackingWidget> {
  IO.Socket? socket;
  StreamSubscription<Position>? _positionSubscription;

  String _distanceText = 'Locating';
  String _etaText = 'Calculating';
  Map<String, dynamic>? _driverLocation;
  bool _driverNearbyDialogShown = false;

  @override
  void initState() {
    super.initState();
    _connectSocket();
  }

  void _connectSocket() {
    socket = IO.io(Config.imageurl, <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true,
      'reconnection': true,
      'reconnectionAttempts': 5,
      'reconnectionDelay': 2000,
    });

    socket!.onConnect((_) {
      print('[socket] ✅ Connected to server');
      _startRideTracking();
    });

    socket!.onDisconnect((_) => print('[socket] ❌ Disconnected from server'));
    socket!.onConnectError((err) => print('[socket] ⚠️ Connect error: $err'));
    socket!.onError((err) => print('[socket] 🔥 Socket error: $err'));

    // Debug all socket events
    socket!.onAny((event, data) {
      print('[socket] 🛰️ Socket Event: $event');
      print('[socket] 📦 Data: $data');
    });

    // Handle driver updates
    socket!.on('driver_location_update', (data) {
      _handleTrackingData(Map<String, dynamic>.from(data));
    });

    // Handle tracking started (some backends send data here)
    socket!.on('tracking_started', (data) {
      _handleTrackingData(Map<String, dynamic>.from(data));
    });

    // Handle driver nearby
    socket!.on('driver_nearby', (data) {
      if (!_driverNearbyDialogShown) {
        _driverNearbyDialogShown = true;
        _showDriverNearbyDialog(data['message'] ?? 'Your driver is nearby.');
      }
    });

    socket!.on('Parcel_Ride_Complete_Notify', (data) {
      debugPrint('Received Ride Complete Notification: $data');
      _handlePendingPaymentNotification(data);
    });
    socket!.on('Ride_Complete_Notify', (data) {
      debugPrint('Received Ride Complete Notification: $data');
      _handlePendingPaymentNotification(data);
    });
  }

  void _handlePendingPaymentNotification(dynamic data) {
    if (data is Map<String, dynamic>) {
      debugPrint('Ride Complete Notification:');
      debugPrint('Data: $data');

      if (!mounted) return;

      // Skip if RideCompletePaymentScreen is already open
      if (RideCompletePaymentScreen.isOpen) {
        debugPrint('RideTrackingWidget: Payment screen already open — skipping navigation');
        return;
      }

      setState(() {});

      // Close "Set your price" (or any) bottom sheet so it is not visible after ride completed
      if (Get.isBottomSheetOpen == true) Get.back();

      // Get request_id from notification data, fallback to widget.rideId
      final requestId = data['request_id']?.toString() ?? widget.rideId;
      debugPrint('Using requestId: $requestId for RideCompletePaymentScreen');

      // Navigate to payment screen — ride ended, payment is pending
      Get.offAll(() => RideCompletePaymentScreen(
        requestId: requestId,
        bookingType: "taxi",
      ));
    }
  }

  void _handleTrackingData(Map<String, dynamic> data) {
    if (!mounted) return;

    print('🚗 Driver update received: $data');

    final distanceText = data['distance']?['text']?.toString();
    final etaValue = data['eta']?.toString();
    final driverLat = data['driver_info']?['latitude'];
    final driverLon = data['driver_info']?['longitude'];

    setState(() {
      _distanceText = (distanceText != null && distanceText.isNotEmpty)
          ? distanceText
          : 'Locating';
      _etaText = (etaValue != null && etaValue.isNotEmpty && etaValue != '--')
          ? etaValue
          : 'Calculating';

      if (driverLat != null && driverLon != null) {
        _driverLocation = {
          'lat': driverLat,
          'lon': driverLon,
        };
      }
    });
  }

  Future<void> _startRideTracking() async {
    try {
      // Check permission before accessing location
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint('Location permission denied — skipping ride tracking');
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
      );

      socket?.emit('start_ride_tracking', {
        'customer_id': widget.customerId,
        'driver_id': widget.driverId,
        'ride_id': widget.rideId,
        'customer_lat': position.latitude,
        'customer_lon': position.longitude,
      });

      // Stream for continuous customer updates
      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: 5,
        ),
      ).handleError((e) {
        // Absorb iOS kCLErrorDomain errors when app is backgrounded
        debugPrint('Position stream error (handled): $e');
      }).listen((pos) {
        socket?.emit('update_customer_location', {
          'ride_id': widget.rideId,
          'customer_lat': pos.latitude,
          'customer_lon': pos.longitude,
        });
      });
    } catch (e) {
      print('❌ Error getting location: $e');
    }
  }

  void _showDriverNearbyDialog(String message) {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated Icon or Illustration
                Container(
                  height: 80,
                  width: 80,
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.directions_car_rounded,
                    color: Colors.green,
                    size: 50,
                  ),
                ),
                const SizedBox(height: 16),

                // Title
                Text(
                  'Driver Arrived!',
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),

                // Message
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey[700],
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),

                // Action Button
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.check_circle_outline,
                        color: Colors.white, size: 20),
                    label: Text(
                      'Got it',
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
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
  void dispose() {
    _positionSubscription?.cancel();
    socket?.emit('stop_ride_tracking', {'ride_id': widget.rideId});
    socket?.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Distance & ETA
        Text(
          _distanceText == 'Locating' ? 'Locating' : "Nearby $_distanceText",
          style: TextStyle(
              fontFamily: AppFonts.fontFamily, color: notifier.textColor),
        ),
        Text(
          _etaText,
          style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontWeight: FontWeight.bold,
              fontSize: 16),
        ),
        // Row(
        //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
        //   children: [
        //     _infoColumn('Distance', _distanceText, Colors.blue),
        //     _infoColumn('ETA', _etaText, Colors.green),
        //   ],
        // ),
      ],
    );
  }
}
