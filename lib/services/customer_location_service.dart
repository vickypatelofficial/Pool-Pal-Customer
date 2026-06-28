// Persistent foreground-service isolate that keeps emitting the customer's
// GPS position to the assigned driver from booking-accept through pickup-OTP
// verify — surviving foreground, background, AND terminated states.
//
// Why a separate isolate (not just geolocator's foreground-service mode)?
//   The Geolocator foregroundNotificationConfig keeps the OS service alive,
//   but when the user swipes the customer app from recents, Flutter's main
//   UI isolate is killed by the system. The dart-side `socket.emit` callback
//   on the GPS stream stops firing. By moving the GPS subscription + socket
//   emit into a flutter_background_service isolate, both survive swipe-away
//   because flutter_background_service runs the entry-point in its own
//   dedicated isolate inside a real Android foreground service.
//
// Communication:
//   driver_detail_screen.dart starts the service via
//   `CustomerLocationService.start(...)` with driver_id, request_id,
//   customer_id (c_id), and the socket base URL. It stops the service via
//   `CustomerLocationService.stop()` once OTP is verified (status 3).

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/firebase_options.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class CustomerLocationService {
  static const String _notificationChannelId = 'poolpal_customer_loc_channel';
  static const int _notificationId = 8819;

  /// One-time setup. Call from main() before runApp() so the service is
  /// ready to be started later. Safe to call multiple times — the plugin
  /// is idempotent.
  static Future<void> initialize() async {
    // Android 8+ requires a notification channel to exist BEFORE the
    // foreground service tries to post its initial notification. Without
    // this, startForeground() throws CannotPostForegroundServiceNotification­
    // Exception and the app crashes at cold start. flutter_background_service
    // does NOT create the channel itself (per its own docs).
    if (defaultTargetPlatform == TargetPlatform.android) {
      const channel = AndroidNotificationChannel(
        _notificationChannelId,
        'Ride in progress',
        description:
            'Shows while your live location is being shared with the driver.',
        importance: Importance.low,
      );
      try {
        await FlutterLocalNotificationsPlugin()
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(channel);
      } catch (e) {
        debugPrint('⚠️ [CustomerLocSvc] channel create failed: $e');
      }
    }

    final service = FlutterBackgroundService();
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: _onStart,
        // Manual start — we only start when a driver accepts a booking.
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: _notificationChannelId,
        initialNotificationTitle: 'Ride in progress',
        initialNotificationContent:
            'Sharing your location with your driver for pickup.',
        foregroundServiceNotificationId: _notificationId,
        foregroundServiceTypes: [AndroidForegroundType.location],
      ),
      iosConfiguration: IosConfiguration(
        onForeground: _onStart,
        // iOS background isolates are heavily restricted; we still register
        // a no-op handler so the binding is satisfied.
        onBackground: _onIosBackground,
        autoStart: false,
      ),
    );
  }

  /// Start emitting location to the given driver. Idempotent — calling
  /// while already running just replaces the routing payload so a new
  /// driver / request gets the pings.
  static Future<void> start({
    required String driverId,
    required String requestId,
    required String customerId,
    required String socketUrl,
  }) async {
    debugPrint('🟡 [CustomerLocSvc] ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('🟡 [CustomerLocSvc] start() called');
    debugPrint('🟡 [CustomerLocSvc]   driver=$driverId');
    debugPrint('🟡 [CustomerLocSvc]   request=$requestId');
    debugPrint('🟡 [CustomerLocSvc]   customer=$customerId');
    debugPrint('🟡 [CustomerLocSvc]   socket=$socketUrl');

    final service = FlutterBackgroundService();
    bool running = false;
    try {
      running = await service.isRunning();
    } catch (e) {
      debugPrint('🟡 [CustomerLocSvc] isRunning() failed: $e');
    }
    debugPrint('🟡 [CustomerLocSvc]   service.isRunning()=$running');

    if (!running) {
      debugPrint('🟡 [CustomerLocSvc]   → startService()');
      try {
        final ok = await service.startService();
        debugPrint('🟡 [CustomerLocSvc]   startService() returned $ok');
      } catch (e) {
        debugPrint('🟡 [CustomerLocSvc]   startService() FAILED: $e');
      }
    }

    // Send the routing payload to the isolate. We do this even on a fresh
    // start so the isolate has the IDs before the first GPS event fires —
    // the isolate's `onStart` listens for this on its first tick.
    debugPrint('🟡 [CustomerLocSvc]   → invoke setRoute');
    service.invoke('setRoute', {
      'driver_id': driverId,
      'request_id': requestId,
      'customer_id': customerId,
      'socket_url': socketUrl,
    });
    debugPrint('🟡 [CustomerLocSvc] start() done');
    debugPrint('🟡 [CustomerLocSvc] ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  }

  /// Stop the service entirely. Safe to call even if not running.
  static Future<void> stop() async {
    final service = FlutterBackgroundService();
    final running = await service.isRunning();
    debugPrint('🟡 [CustomerLocSvc] stop() running=$running');
    if (running) {
      service.invoke('stopService');
    }
  }

  /// Self-heal: when the customer app cold-launches OR comes back to the
  /// foreground, ask the backend if there's still an active ride for this
  /// customer that hasn't been OTP-verified. If yes, kick the location
  /// service back on. Covers cases like:
  ///   • User opens the app after force-stopping it during a ride
  ///   • Phone rebooted while a ride was active
  ///   • Service was somehow killed by aggressive OEM battery savers
  static Future<void> recoverIfActiveRide() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('userLogin');
      if (raw == null || raw.isEmpty) {
        debugPrint('🟡 [CustomerLocSvc/Recover] no userLogin in prefs — skip');
        return;
      }
      Map<String, dynamic>? login;
      try {
        login = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {}
      final uid = login?['id']?.toString();
      if (uid == null || uid.isEmpty) {
        debugPrint('🟡 [CustomerLocSvc/Recover] login JSON has no id — skip');
        return;
      }

      debugPrint('🟡 [CustomerLocSvc/Recover] checking active ride for uid=$uid');

      final url = '${Config.baseurl}all_service_request';
      final body = jsonEncode({
        'uid': uid,
        'status': 'upcoming',
        'booking_type': 'taxi',
      });
      final resp = await http
          .post(
            Uri.parse(url),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 8));

      if (resp.statusCode != 200) {
        debugPrint('🟡 [CustomerLocSvc/Recover] HTTP ${resp.statusCode} — skip');
        return;
      }

      final parsed = jsonDecode(resp.body) as Map<String, dynamic>;
      if (parsed['Result'] != true) {
        debugPrint('🟡 [CustomerLocSvc/Recover] Result=false — no active ride');
        return;
      }

      final list = (parsed['Reuqest_list'] as List?) ?? const [];
      if (list.isEmpty) {
        debugPrint('🟡 [CustomerLocSvc/Recover] empty request list — no active ride');
        return;
      }

      // Find the first ride where the driver has been assigned but OTP not
      // yet verified. Status mapping per backend:
      //   '0' Pending, '1' Accepted, '2' Driver Arrived, '3' Ride Started,
      //   '4' Cancelled, '8' Completed, '9' Rejected.
      // We start the service for status '1' or '2' only.
      Map? active;
      for (final r in list) {
        if (r is Map) {
          final st = r['status']?.toString();
          final dId = r['d_id']?.toString();
          if ((st == '1' || st == '2') && dId != null && dId.isNotEmpty) {
            active = r;
            break;
          }
        }
      }

      if (active == null) {
        debugPrint('🟡 [CustomerLocSvc/Recover] no in-progress ride (status 1/2)');
        return;
      }

      final driverId = active['d_id']?.toString() ?? '';
      final requestId = active['id']?.toString() ?? '';
      debugPrint('🟡 [CustomerLocSvc/Recover] FOUND active ride — '
          'request=$requestId driver=$driverId status=${active['status']}');

      await CustomerLocationService.start(
        driverId: driverId,
        requestId: requestId,
        customerId: uid,
        socketUrl: Config.imageurl,
      );
    } catch (e) {
      debugPrint('🟡 [CustomerLocSvc/Recover] error: $e');
    }
  }
}

// ── Service isolate entry points ─────────────────────────────────────────

/// iOS background callback — must return bool. We don't do work here because
/// iOS doesn't allow long-running background isolates; main flow runs in
/// onForeground (which is essentially the foreground/active state on iOS).
@pragma('vm:entry-point')
FutureOr<bool> _onIosBackground(ServiceInstance service) async {
  return true;
}

@pragma('vm:entry-point')
void _onStart(ServiceInstance service) async {
  // The plugin's docs require ensureInitialized() inside the isolate so
  // platform channels (Geolocator, etc.) work from this separate isolate.
  DartPluginRegistrant.ensureInitialized();

  debugPrint('🟡 [CustomerLocSvc/Isolate] onStart() — isolate alive');

  // Routing payload — populated by the first `setRoute` invoke from the UI.
  String? driverId;
  String? requestId;
  String? customerId;
  String? socketUrl;

  IO.Socket? socket;
  StreamSubscription<Position>? gpsSub;
  DateTime? lastEmit;
  Position? lastKnownPos;
  Timer? heartbeatTimer;

  // Inline helper so we can re-emit the same {c_id, d_id, request_id, lat,
  // lng} payload from three different code paths (GPS event, socket-connect,
  // and heartbeat) without copy-pasting the field shape.
  void emitPing(Position pos, {required String reason}) {
    if (driverId == null || requestId == null || customerId == null) {
      return; // no route yet
    }
    final connected = socket?.connected ?? false;
    debugPrint('🟡 [CustomerLocSvc/Isolate] emit ($reason) '
        'lat=${pos.latitude.toStringAsFixed(6)} '
        'lng=${pos.longitude.toStringAsFixed(6)} '
        'd_id=$driverId connected=$connected');
    if (!connected) {
      // No socket → drop, but stash the position so the on-connect handler
      // and heartbeat can pick it up later.
      return;
    }
    try {
      socket?.emit('C_CustomerLocation', {
        'c_id': customerId,
        'd_id': driverId,
        'request_id': requestId,
        'latitude': pos.latitude,
        'longitude': pos.longitude,
      });
      lastEmit = DateTime.now();
    } catch (e) {
      debugPrint('🟡 [CustomerLocSvc/Isolate] emit failed: $e');
    }
  }

  void connectSocket(String url) {
    if (socket != null && socket!.connected) return;
    debugPrint('🟡 [CustomerLocSvc/Isolate] connecting socket to $url');
    socket = IO.io(
      url,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionDelay(2000)
          .setReconnectionAttempts(0x7FFFFFFF)
          .build(),
    );
    socket!.onConnect((_) {
      debugPrint('🟡 [CustomerLocSvc/Isolate] socket connected');
      // Force a ping the moment the socket comes up — fixes the case where
      // the GPS stream fired before the socket was ready (its emit was
      // dropped with connected=false). Also covers reconnect after a
      // network blip.
      if (lastKnownPos != null) {
        emitPing(lastKnownPos!, reason: 'on-connect');
      } else {
        Geolocator.getCurrentPosition()
            .then((p) {
              lastKnownPos = p;
              emitPing(p, reason: 'on-connect/getCurrent');
            })
            .catchError((e) {
              debugPrint('🟡 [CustomerLocSvc/Isolate] '
                  'on-connect getCurrentPosition failed: $e');
            });
      }
    });
    socket!.onDisconnect((_) {
      debugPrint('🟡 [CustomerLocSvc/Isolate] socket disconnected');
    });
    socket!.onConnectError((e) {
      debugPrint('🟡 [CustomerLocSvc/Isolate] socket connect error: $e');
    });
  }

  // 10-second heartbeat: even when the customer is stationary (Geolocator
  // never fires a new event), we re-emit the last known position so the
  // server's tbl_cart_vehicle.last_customer_lat/lng stays fresh and the
  // driver gets a SEED hit when they re-open the map screen.
  void startHeartbeat() {
    heartbeatTimer?.cancel();
    heartbeatTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (lastKnownPos != null) {
        emitPing(lastKnownPos!, reason: 'heartbeat');
      }
    });
  }

  Future<void> startGpsStream() async {
    if (gpsSub != null) return;
    final settings = Platform.isAndroid
        ? AndroidSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 5,
            // The flutter_background_service already runs as a foreground
            // service — geolocator does NOT need its own foreground config
            // here (would create a duplicate notification).
          )
        : AppleSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 5,
            pauseLocationUpdatesAutomatically: false,
            allowBackgroundLocationUpdates: true,
            showBackgroundLocationIndicator: true,
          );
    debugPrint('🟡 [CustomerLocSvc/Isolate] subscribing to GPS stream');
    gpsSub = Geolocator.getPositionStream(locationSettings: settings).listen(
      (Position pos) {
        lastKnownPos = pos;
        if (driverId == null || requestId == null || customerId == null) {
          return; // no route yet
        }
        final now = DateTime.now();
        if (lastEmit != null &&
            now.difference(lastEmit!) < const Duration(seconds: 4)) {
          return; // throttle to one emit per 4s
        }
        emitPing(pos, reason: 'gps-stream');
      },
      onError: (e) {
        debugPrint('🟡 [CustomerLocSvc/Isolate] GPS stream error: $e');
      },
    );
    // Heartbeat keeps the server's last-position fresh when the customer is
    // stationary (no GPS events fire for a parked phone).
    startHeartbeat();
  }

  // Receive routing info from the UI. This can fire multiple times if the
  // user starts a new ride without stopping the old service — we just
  // replace the IDs.
  service.on('setRoute').listen((event) async {
    if (event == null) return;
    driverId = event['driver_id']?.toString();
    requestId = event['request_id']?.toString();
    customerId = event['customer_id']?.toString();
    final newUrl = event['socket_url']?.toString();
    debugPrint('🟡 [CustomerLocSvc/Isolate] setRoute driver=$driverId '
        'request=$requestId c=$customerId url=$newUrl');
    if (newUrl != null && newUrl != socketUrl) {
      socketUrl = newUrl;
      // URL changed (or first time) — reconnect socket.
      socket?.disconnect();
      socket?.dispose();
      socket = null;
      connectSocket(socketUrl!);
    }
    // Make sure GPS stream is alive once we have a route.
    await startGpsStream();

    // Force a ping right after setRoute so the server gets at least one
    // saved last-customer-location for this ride immediately, regardless
    // of whether the GPS stream has produced an event yet. The on-connect
    // hook will retry if the socket isn't up yet.
    try {
      lastKnownPos ??= await Geolocator.getCurrentPosition();
      if (lastKnownPos != null) {
        emitPing(lastKnownPos!, reason: 'setRoute');
      }
    } catch (e) {
      debugPrint('🟡 [CustomerLocSvc/Isolate] setRoute getCurrentPos failed: $e');
    }
  });

  // Graceful shutdown — called from CustomerLocationService.stop() once OTP
  // is verified or the ride is cancelled.
  service.on('stopService').listen((_) async {
    debugPrint('🟡 [CustomerLocSvc/Isolate] stopService received — shutting down');
    heartbeatTimer?.cancel();
    heartbeatTimer = null;
    await gpsSub?.cancel();
    gpsSub = null;
    socket?.disconnect();
    socket?.dispose();
    socket = null;
    await service.stopSelf();
  });

  // Keep the foreground-service notification's title consistent across
  // Android versions. The plugin allows live updates but the initial
  // notification (set in configure) is already correct.
  if (service is AndroidServiceInstance) {
    service.setAsForegroundService();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FCM background handler — closes the "customer app terminated when driver
// accepts" gap. Without this, the dart isolate is dead at accept time, the
// `acceptvehrequest` socket event is never received, and the location service
// never starts. With this:
//
//   Driver accepts  →  backend FCM ('request_accepted' data payload)
//                  →  Android wakes a dedicated dart bg isolate
//                  →  this handler runs in that isolate
//                  →  CustomerLocationService.start() spawns the foreground
//                     service, which streams live GPS to the driver socket.
//
// MUST be a top-level @pragma('vm:entry-point') function — Flutter looks up
// the entry by reflection when the isolate cold-starts.
// ─────────────────────────────────────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> customerLocationFcmBackgroundHandler(RemoteMessage message) async {
  final data = message.data;
  final type = data['type']?.toString() ?? '';

  // Very visible banner so this is easy to spot in logcat even when the
  // bg isolate cold-launches and produces no other Flutter logs.
  debugPrint('🟡 [CustomerLocSvc/FCM-BG] ═══════════════════════════════════');
  debugPrint('🟡 [CustomerLocSvc/FCM-BG] bg handler INVOKED');
  debugPrint('🟡 [CustomerLocSvc/FCM-BG]   type=$type');
  debugPrint('🟡 [CustomerLocSvc/FCM-BG]   data keys=${data.keys.toList()}');
  debugPrint('🟡 [CustomerLocSvc/FCM-BG]   full data=$data');

  // Accept both the legacy 'request_accepted' notification message
  // (kept for back-compat) and the new data-only 'wake_customer_location'
  // message that fires reliably on terminated apps.
  const wakeTypes = {'request_accepted', 'wake_customer_location'};
  if (!wakeTypes.contains(type)) {
    debugPrint('🟡 [CustomerLocSvc/FCM-BG] type not a wake-type — skip');
    debugPrint('🟡 [CustomerLocSvc/FCM-BG] ═══════════════════════════════════');
    return;
  }

  // Firebase must be initialised inside the bg isolate before any plugin
  // call (the main isolate's Firebase instance is not shared).
  try {
    if (Firebase.apps.isEmpty) {
      debugPrint('🟡 [CustomerLocSvc/FCM-BG]   Firebase.initializeApp()...');
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      debugPrint('🟡 [CustomerLocSvc/FCM-BG]   Firebase init OK');
    } else {
      debugPrint('🟡 [CustomerLocSvc/FCM-BG]   Firebase already initialised');
    }
  } catch (e) {
    debugPrint('🟡 [CustomerLocSvc/FCM-BG]   Firebase init FAILED: $e');
  }

  final driverId = data['driver_id']?.toString();
  // Prefer cart_id (active-ride row) over request_id — matches the foreground
  // socket-accept path so the same ride-id is reported across both routes.
  final cartId = data['cart_id']?.toString();
  final requestId = data['request_id']?.toString();
  final cId = data['c_id']?.toString();
  final routeId = (cartId != null && cartId.isNotEmpty) ? cartId : requestId;

  debugPrint('🟡 [CustomerLocSvc/FCM-BG]   resolved driverId=$driverId');
  debugPrint('🟡 [CustomerLocSvc/FCM-BG]   resolved routeId=$routeId '
      '(cartId=$cartId requestId=$requestId)');
  debugPrint('🟡 [CustomerLocSvc/FCM-BG]   resolved cId=$cId');

  if (driverId == null || driverId.isEmpty ||
      routeId == null || routeId.isEmpty ||
      cId == null || cId.isEmpty) {
    debugPrint('🟡 [CustomerLocSvc/FCM-BG] ABORT — missing IDs');
    debugPrint('🟡 [CustomerLocSvc/FCM-BG] ═══════════════════════════════════');
    return;
  }

  // Make sure the foreground-service plugin is configured (idempotent).
  // The main isolate already calls this in main(), but on cold-launch by
  // the FCM bg isolate the main isolate hasn't run yet.
  try {
    debugPrint('🟡 [CustomerLocSvc/FCM-BG]   CustomerLocationService.initialize()...');
    await CustomerLocationService.initialize();
    debugPrint('🟡 [CustomerLocSvc/FCM-BG]   initialize OK');
  } catch (e) {
    debugPrint('🟡 [CustomerLocSvc/FCM-BG]   initialize FAILED: $e');
  }

  try {
    debugPrint('🟡 [CustomerLocSvc/FCM-BG]   CustomerLocationService.start()...');
    await CustomerLocationService.start(
      driverId: driverId,
      requestId: routeId,
      customerId: cId,
      socketUrl: Config.imageurl,
    );
    debugPrint('🟡 [CustomerLocSvc/FCM-BG]   start() OK');
  } catch (e) {
    debugPrint('🟡 [CustomerLocSvc/FCM-BG]   start FAILED: $e');
  }
  debugPrint('🟡 [CustomerLocSvc/FCM-BG] ═══════════════════════════════════');
}
