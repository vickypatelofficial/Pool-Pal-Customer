import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:geolocator/geolocator.dart';

class RideTrackingService {
  IO.Socket? socket;
  Function(Map<String, dynamic>)? onDriverLocationUpdate;
  Function(Map<String, dynamic>)? onDriverNearby;

  StreamSubscription<Position>? _positionSubscription;

  /// Connect to socket server
  void connect(String serverUrl) {
    if (socket != null && socket!.connected) return;

    socket = IO.io(serverUrl, <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true,
      'reconnection': true,
      'reconnectionAttempts': 5,
      'reconnectionDelay': 2000,
    });

    socket!.onConnect((_) => print('[socket] Connected to server'));
    socket!.onDisconnect((_) => print('[socket] Disconnected from server'));
    socket!.onConnectError((err) => print('[socket] Connect error: $err'));
    socket!.onError((err) => print('[socket] Socket error: $err'));

    socket!.on('driver_location_update', (data) {
      onDriverLocationUpdate?.call(Map<String, dynamic>.from(data));
    });

    socket!.on('driver_nearby', (data) {
      onDriverNearby?.call(Map<String, dynamic>.from(data));
    });

    socket!.on('tracking_started', (data) => print('[socket] Tracking started: $data'));
    socket!.on('tracking_error', (data) => print('[socket] Tracking error: $data'));
  }

  /// Start ride tracking
  Future<void> startRideTracking({
    required String customerId,
    required String driverId,
    required String rideId,
  }) async {
    // Check permission before accessing location
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      print('Location permission denied — skipping ride tracking');
      return;
    }

    Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation);

    socket!.emit('start_ride_tracking', {
      'customer_id': customerId,
      'driver_id': driverId,
      'ride_id': rideId,
      'customer_lat': position.latitude,
      'customer_lon': position.longitude,
    });

    // Listen to customer location changes
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 5,
      ),
    ).handleError((e) {
      // Absorb iOS kCLErrorDomain errors when app is backgrounded
      print('Position stream error (handled): $e');
    }).listen((pos) {
      updateCustomerLocation(rideId, pos.latitude, pos.longitude);
    });
  }

  /// Update customer location
  void updateCustomerLocation(String rideId, double lat, double lon) {
    socket?.emit('update_customer_location', {
      'ride_id': rideId,
      'customer_lat': lat,
      'customer_lon': lon,
    });
  }

  /// Stop tracking
  void stopTracking(String rideId) {
    _positionSubscription?.cancel();
    socket?.emit('stop_ride_tracking', {'ride_id': rideId});
  }

  /// Disconnect socket
  void disconnect() {
    _positionSubscription?.cancel();
    socket?.disconnect();
    socket = null;
  }
}
