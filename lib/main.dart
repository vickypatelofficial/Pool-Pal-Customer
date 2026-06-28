import 'dart:async';
import 'dart:ui';

import 'package:app_links/app_links.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:poolpal/api_code/vihical_driver_detail_api_controller.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/share_track_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/common_code/markers_const.dart';
import 'package:poolpal/api_code/upcoming_request_controller.dart';
import 'package:poolpal/common_code/common_flow_screen.dart'
    show GlobalDriverAcceptClass;
import 'package:poolpal/common_code/locale_controller.dart';
import 'package:poolpal/services/customer_location_service.dart';
import 'auth_screen/splase_screen.dart';
import 'common_code/colore_screen.dart';
import 'common_code/language_translate.dart';
import 'firebase_options.dart';

final GlobalKey<NavigatorState> navigationKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  // runZonedGuarded captures uncaught errors that escape the Flutter error
  // chain (FlutterError.onError / PlatformDispatcher.instance.onError already
  // cover framework + platform-dispatcher errors, but any lower-level zone
  // error would otherwise be lost). Mirrors Firebase Crashlytics guidance.
  await runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();
    debugPrint('🟢 main() step 1 — bindings ready');

    // Wrap Firebase init with a hard timeout — a hung Google Play Services
    // call (rare but observed) can leave the splash showing forever because
    // try/catch only catches throws, not hangs.
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 5));
      debugPrint('🟢 main() step 2 — Firebase init OK');
    } catch (e, s) {
      debugPrint('⚠️ Firebase init failed/timed out, continuing without it: $e\n$s');
    }

    // Pass all Flutter framework errors to Crashlytics
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

    // Pass all uncaught async errors (outside Flutter framework) to Crashlytics
    PlatformDispatcher.instance.onError = (error, stack) {
      // iOS location errors when app is backgrounded — not a real crash
      final msg = error.toString();
      if (msg.contains('kCLErrorDomain')) {
        debugPrint('Ignoring iOS location error (app backgrounded): $msg');
        return true;
      }
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };

    initMarkersIcons();
    // fetchMapKey runs in the background — blocking main() on a backend
    // round-trip can keep the native splash up indefinitely if DNS or the
    // socket connect stalls past the HTTP timeout. The hardcoded fallback
    // key in Config.mapkey is used until the real key arrives.
    unawaited(Config.fetchMapKey());
    debugPrint('🟢 main() step 3 — markers + map key dispatched');

    // Configure the persistent foreground-service that streams the
    // customer's GPS to the assigned driver. autoStart is false — the
    // service is only launched when a driver accepts a booking, and is
    // stopped after pickup-OTP verify. Initializing here just registers
    // the platform-channel config; it doesn't start any work yet.
    try {
      await CustomerLocationService.initialize();
      debugPrint('🟢 main() step 3b — CustomerLocationService ready');
    } catch (e) {
      debugPrint('⚠️ CustomerLocationService.initialize failed: $e');
    }

    // Wake the foreground location service even when the customer app is
    // fully terminated at the moment the driver accepts. Without this, the
    // dart isolate is dead, the `acceptvehrequest` socket event is missed,
    // and the driver's map never receives the customer's live position.
    // The handler is a top-level @pragma('vm:entry-point') function in
    // customer_location_service.dart; Android wakes a dedicated bg isolate
    // to run it when a 'request_accepted' FCM data payload arrives.
    try {
      FirebaseMessaging.onBackgroundMessage(
        customerLocationFcmBackgroundHandler,
      );
      debugPrint('🟢 main() step 3c — FCM bg handler registered');
    } catch (e) {
      debugPrint('⚠️ FCM bg handler registration failed: $e');
    }

    // Self-heal at cold launch: if there's already an active ride (driver
    // accepted, OTP not yet verified) but the foreground service isn't
    // running — for example after a force-stop, OEM kill, or reboot —
    // restart it now. The check uses the existing /all_service_request
    // endpoint with status=upcoming. Fire-and-forget — failure is silent.
    unawaited(
      CustomerLocationService.recoverIfActiveRide().then(
        (_) => debugPrint('🟢 main() step 3d — recoverIfActiveRide() done'),
        onError: (e) => debugPrint('⚠️ recoverIfActiveRide failed: $e'),
      ),
    );

    // Initialize locale controller
    Get.put(LocaleController());
    Get.put(UpcomingRequestController());
    Get.put(GlobalDriverAcceptClass());
    debugPrint('🟢 main() step 4 — Get controllers registered');

    debugPrint('🟢 main() complete — calling runApp');
    runApp(const MyApp());
  }, (error, stack) {
    // Zone errors: report to Crashlytics (if it was initialized).
    try {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    } catch (_) {
      debugPrint('⚠️ Zone error (Crashlytics unavailable): $error\n$stack');
    }
  });
}

double screenHeight = 0;
double screenWidth = 0;

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState(){
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appLinks = AppLinks();
    _initDeepLinks();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Release the deep-link subscription so the root MyApp state doesn't
    // leak a stream listener across hot restarts / rebuilds.
    _linkSub?.cancel();
    _linkSub = null;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // On resume, re-check active ride and restart the location service
      // if needed. Covers OEM kills + the user manually re-opening the
      // app after force-stopping it.
      debugPrint('🟢 [MyApp] resumed — running recoverIfActiveRide()');
      unawaited(CustomerLocationService.recoverIfActiveRide());
    }
  }

  void _initDeepLinks() {
    // Handle link when app is opened from a terminated state
    _appLinks.getInitialLink().then((uri) {
      if (uri != null) _handleDeepLink(uri);
    });

    // Handle link when app is already running. Store the subscription so
    // dispose() can cancel it — previously the handle was thrown away and
    // the listener lived forever.
    _linkSub = _appLinks.uriLinkStream.listen((uri) {
      _handleDeepLink(uri);
    });
  }

  void _handleDeepLink(Uri uri) {
    // ── PoolPal ride tracking link ──────────────────────────────────
    if (uri.host == 'poolpal.techlanditsolutions.com' &&
        uri.pathSegments.length >= 2 &&
        uri.pathSegments[0] == 'track') {
      final shareCode = uri.pathSegments[1];
      if (shareCode.isNotEmpty) _openRideByShareCode(shareCode);
      return;
    }

    // ── Google Maps shared link → pre-fill drop location ───────────
    // maps.app.goo.gl is the short link from the Google Maps "Share" button
    if (uri.host == 'maps.app.goo.gl') {
      _resolveShortLinkAndHandle(uri);
      return;
    }

    final isGoogleMaps = uri.host == 'maps.google.com' ||
        uri.host == 'www.google.com' ||
        uri.host == 'goo.gl';
    if (isGoogleMaps) {
      _handleGoogleMapsLink(uri);
    }
  }

  /// Follow the redirect on a maps.app.goo.gl short link to get the real URL,
  /// then pass it to _handleGoogleMapsLink for coord extraction.
  Future<void> _resolveShortLinkAndHandle(Uri shortUri) async {
    try {
      final client = http.Client();
      try {
        // Send a HEAD request — we only need the redirect location, not the body
        final res = await client.send(http.Request('HEAD', shortUri));
        final location = res.headers['location'];
        if (location != null && location.isNotEmpty) {
          final resolved = Uri.tryParse(location);
          if (resolved != null) {
            await _handleGoogleMapsLink(resolved);
            return;
          }
        }
      } finally {
        client.close();
      }
    } catch (e) {
      debugPrint('[DeepLink] Failed to resolve short link $shortUri: $e');
    }
    // Fallback: try to extract coords from the short URL itself (some contain ?q=)
    await _handleGoogleMapsLink(shortUri);
  }

  /// Parse a Google Maps URL, extract the destination, and pre-fill
  /// the drop location on the home/booking screen.
  Future<void> _handleGoogleMapsLink(Uri uri) async {
    double? lat;
    double? lng;
    String placeName = '';

    // Format 1: ?q=lat,lng or ?q=Place+Name
    final q = uri.queryParameters['q'];
    if (q != null && q.isNotEmpty) {
      final coords = _parseCoordsFromString(q);
      if (coords != null) {
        lat = coords.$1;
        lng = coords.$2;
      } else {
        placeName = q.replaceAll('+', ' ');
      }
    }

    // Format 2: /maps/place/Name/@lat,lng,zoom or /maps/@lat,lng,zoom
    if (lat == null) {
      for (final seg in uri.pathSegments) {
        if (seg.startsWith('@')) {
          final coords = _parseCoordsFromString(seg.substring(1));
          if (coords != null) {
            lat = coords.$1;
            lng = coords.$2;
            break;
          }
        }
      }
      // Extract place name from path: /maps/place/Hitech+City/...
      final placeIdx = uri.pathSegments.indexOf('place');
      if (placeIdx != -1 && placeIdx + 1 < uri.pathSegments.length) {
        placeName = Uri.decodeComponent(
            uri.pathSegments[placeIdx + 1].replaceAll('+', ' '));
      }
    }

    // Format 3: ?destination=lat,lng (directions link)
    if (lat == null) {
      final dest = uri.queryParameters['destination'];
      if (dest != null) {
        final coords = _parseCoordsFromString(dest);
        if (coords != null) {
          lat = coords.$1;
          lng = coords.$2;
        } else {
          placeName = dest.replaceAll('+', ' ');
        }
      }
    }

    // If we have coords but no name, reverse-geocode to get a readable name
    if (lat != null && lng != null && placeName.isEmpty) {
      try {
        final placemarks = await placemarkFromCoordinates(lat, lng);
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          placeName = [p.name, p.locality, p.administrativeArea]
              .where((s) => s != null && s.isNotEmpty)
              .join(', ');
        }
      } catch (_) {}
    }

    if ((lat == null || lng == null) && placeName.isEmpty) {
      debugPrint('[DeepLink] Could not extract destination from Google Maps URL: $uri');
      return;
    }

    debugPrint('[DeepLink] Google Maps → lat=$lat, lng=$lng, name=$placeName');

    // Pre-fill the global drop location globals
    if (lat != null && lng != null) {
      latitudedrop = lat;
      longitudedrop = lng;
    }
    droptitle = placeName;
    dropsubtitle = '';
    dropcontroller.text = placeName;

    // Navigate to home screen — the drop field will be pre-filled
    final nav = navigationKey.currentState;
    if (nav != null) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => BottomNavBarScreen(selectvihical: false)),
        (route) => false,
      );
    }
  }

  /// Parse "lat,lng" or "lat,lng,zoom" from a string. Returns null if not valid coords.
  (double, double)? _parseCoordsFromString(String s) {
    final parts = s.split(',');
    if (parts.length < 2) return null;
    final lat = double.tryParse(parts[0].trim());
    final lng = double.tryParse(parts[1].trim());
    if (lat == null || lng == null) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return (lat, lng);
  }

  Future<void> _openRideByShareCode(String shareCode) async {
    final controller = Get.put(VihicalDriverDetailApiController());
    final result = await controller.fetchByShareCode(shareCode: shareCode);

    if (result['Result'] != true) {
      debugPrint('Deep link: ride not found for share code $shareCode');
      return;
    }

    final detail = controller.vihicalDriverDetailModel?.acceptedDDetail;
    if (detail == null) {
      debugPrint('Deep link: detail missing for share code $shareCode');
      return;
    }

    final nav = navigationKey.currentState;
    if (nav != null) {
      nav.push(
        MaterialPageRoute(
          builder: (_) =>
              ShareTrackScreen(shareCode: shareCode, detail: detail),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final LocaleController localeController = Get.find<LocaleController>();
    screenHeight = MediaQuery.of(context).size.height;
    screenWidth = MediaQuery.of(context).size.width;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => ColorNotifier(),
        ),
        ChangeNotifierProvider(create: (_) => BottomNavProvider()),
      ],
      child: ScreenUtilInit(
          designSize: const Size(360, 690),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (_, child) {
            return Obx(() => GetMaterialApp(
                  title: "PoolPal",
                  debugShowCheckedModeBanner: false,
                  translations: AppTranslations(),
                  locale: localeController.locale.value,
                  navigatorKey: navigationKey,
                  theme: ThemeData(
                    // fontFamily: 'SofiaRegular',
                    useMaterial3: false,
                    primaryColor: primaryColor,
                    colorScheme: ColorScheme.fromSeed(
                      seedColor: primaryColor,
                      primary: primaryColor,
                      onPrimary: Colors.black,
                    ),
                    elevatedButtonTheme: ElevatedButtonThemeData(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.black,
                      ),
                    ),
                    splashColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    dividerColor: Colors.transparent,
                  ),
                  home: const Splase_Screen(),
                ));
          }),
    );
  }
}
