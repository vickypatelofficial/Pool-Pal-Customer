import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:poolpal/common_code/common_button.dart' show showAppToast;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/utills/api_handler.dart';
import 'package:poolpal/api_code_goods/auth_local_storage.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/driver_startride_screen.dart';
import 'package:poolpal/app_screen/ride_complete_payment_screen.dart';
import 'package:poolpal/app_screen/driver_detail_screen.dart' show DriverDetailScreen, driverDetailOpenChatSheet;
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/app_screen/home_screen.dart' show driver_id, request_id;
import 'package:poolpal/firebase_options.dart';
import 'package:poolpal/main.dart';
import 'package:poolpal/widget/route_deviation_dialog.dart';

var decodeUid;
var userId;

/// 🔔 Android Notification Channel
const AndroidNotificationChannel importantChannel = AndroidNotificationChannel(
  'important_alerts',
  'Important Alerts',
  description: 'Receive important alerts like ride or parcel requests.',
  importance: Importance.high,
  playSound: true,
);

/// Last known message data from onMessage (foreground). Used as fallback when tap payload is empty.
Map<String, dynamic>? lastKnownMessageData;

/// 📦 FCM background handler (runs when app is killed/backgrounded)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

/// 📩 Tap handler for background local notifications
@pragma('vm:entry-point')
void handleBackgroundNotification(NotificationResponse response) {
  try {
    if (response.payload != null && response.payload!.isNotEmpty) {
      jsonDecode(response.payload!) as Map<String, dynamic>;
    }
  } catch (e) {}
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localPlugin =
      FlutterLocalNotificationsPlugin();
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// 🔧 Initialize all notifications and FCM
  Future<void> initNotifications() async {
    try {
      try {
        Firebase.app();
      } catch (e) {
        await Firebase.initializeApp(
                options: DefaultFirebaseOptions.currentPlatform)
            .timeout(const Duration(seconds: 5));
      }

      await _createNotificationChannel();
      await _requestPermissions();
      await _initializeLocalNotifications();
      await _initializeFCMToken();
      _listenTokenRefresh();
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('📩 [FCM] onMessage (foreground): type=${message.data['type']}, data=${message.data}');
        try {
          lastKnownMessageData = Map<String, dynamic>.from(message.data);
        } catch (_) {
          lastKnownMessageData = {};
        }
        final type = message.data['type'];
        if (type == 'chat' || type == 'message' || type == 'chat_message') {
          // App is in foreground — open chat sheet directly instead of
          // showing a notification the user has to tap.
          _openChatFlowFromNotification(
              Map<String, dynamic>.from(message.data));
        } else {
          _showLocalNotification(message);
        }
      });
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageNavigation);

      try {
        final initialMessage = await _messaging
            .getInitialMessage()
            .timeout(const Duration(seconds: 3));
        if (initialMessage != null) {
          _handleMessageNavigation(initialMessage);
        }
      } catch (e) {}
    } catch (e, _) {}
  }

  /// 🧩 Ask user permission for notifications
  ///
  /// Android: re-request on every cold start. The system pops the
  /// POST_NOTIFICATIONS dialog until the user permanently denies (two
  /// "Don't allow" taps on Android 13+). On permanent denial we set a
  /// process-level flag the UI can read to surface an "Open Settings"
  /// banner.
  ///
  /// iOS: Firebase's requestPermission is the only path that asks; iOS
  /// only allows the prompt once per install, so we don't re-call after
  /// the user has resolved it once.
  Future<void> _requestPermissions() async {
    try {
      if (Platform.isAndroid) {
        final status = await Permission.notification.request();
        debugPrint(
            '🔔 [customer] Android notification permission after request: $status');
        if (status.isPermanentlyDenied) {
          _shouldShowNotificationSettingsPrompt = true;
        }
        return;
      }

      // iOS
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('notif_permission_asked', true);
      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        return;
      }
      final status = await Permission.notification.status;
      if (status.isPermanentlyDenied) {
        showAppToast(
            "Please enable notifications in Settings to receive alerts.");
      }
    } catch (e, _) {}
  }

  /// Set true when Android reports POST_NOTIFICATIONS as permanently
  /// denied, so the home screen can show an "Open Settings" banner.
  static bool _shouldShowNotificationSettingsPrompt = false;
  static bool get shouldShowNotificationSettingsPrompt =>
      _shouldShowNotificationSettingsPrompt;
  static void consumeNotificationSettingsPrompt() =>
      _shouldShowNotificationSettingsPrompt = false;

  /// Opens the OS settings page for this app so the user can flip
  /// notifications back on after a permanent denial.
  static Future<void> openNotificationSettings() async {
    await openAppSettings();
  }

  /// 🛠️ Create Android notification channel
  Future<void> _createNotificationChannel() async {
    final android = _localPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(importantChannel);
  }

  /// 🎯 Setup local notification plugin
  Future<void> _initializeLocalNotifications() async {
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _localPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        // this can be async, but the local notifications plugin expects a void callback.
        // forward to our async handler:
        _onNotificationTap(response);
      },
      onDidReceiveBackgroundNotificationResponse: handleBackgroundNotification,
    );
  }

  /// 🔔 Show local notification (foreground messages)
  Future<void> _showLocalNotification(RemoteMessage message) async {
    try {
      // Merge data + notification into a single payload so tap has everything
      final merged = <String, dynamic>{};
      if (message.data.isNotEmpty) {
        try {
          merged.addAll(Map<String, dynamic>.from(message.data));
        } catch (e) {}
      }

      final notification = message.notification;

      // Suppress silent data-only FCMs (location wake-up, state-sync signals
      // from the backend that have no title/body). Without this guard we
      // fall through to the 'New Alert' / empty-body fallback below and post
      // an empty tray notification every time the backend pings the app.
      final notifTitle = notification?.title;
      final notifBody = notification?.body;
      final dataTitle = merged['title']?.toString();
      final dataBody = merged['body']?.toString();
      final hasTitle = (notifTitle != null && notifTitle.isNotEmpty) ||
          (dataTitle != null && dataTitle.isNotEmpty);
      final hasBody = (notifBody != null && notifBody.isNotEmpty) ||
          (dataBody != null && dataBody.isNotEmpty);
      if (!hasTitle && !hasBody) return;

      // Prefer notification.title/body if available, fallback to data fields
      final title = notifTitle ?? dataTitle ?? 'New Alert';
      final body = notifBody ?? dataBody ?? '';

      // Ensure merged keys are string-safe
      final safeMerged = merged.map((k, v) => MapEntry(k.toString(), v));

      const androidDetails = AndroidNotificationDetails(
        'important_alerts',
        'Important Alerts',
        channelDescription: 'Ride and parcel alerts for customers',
        importance: Importance.max,
        priority: Priority.high,
      );

      final details = NotificationDetails(android: androidDetails);

      await _localPlugin.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title,
        body,
        details,
        payload: jsonEncode(safeMerged),
      );
    } catch (e, _) {}
  }

  /// 🚀 Handle notification tap (foreground/local)
  /// This is async and uses multiple fallbacks to obtain navigation data.
  Future<void> _onNotificationTap(NotificationResponse response) async {
    debugPrint('👆 [FCM] _onNotificationTap — payload: ${response.payload}');
    Map<String, dynamic>? data;
    String dataSource = 'none';

    if (response.payload != null && response.payload!.isNotEmpty) {
      try {
        data = jsonDecode(response.payload!) as Map<String, dynamic>;
        dataSource = 'payload';
      } catch (e) {
        debugPrint('⚠️ [FCM] payload parse error: $e');
      }
    }

    if ((data == null || data.isEmpty) && lastKnownMessageData != null) {
      data = Map<String, dynamic>.from(lastKnownMessageData!);
      lastKnownMessageData = null; // consume it so stale data can't re-trigger navigation
      dataSource = 'lastKnownMessageData';
    }

    if (data == null || data.isEmpty) {
      try {
        final initial = await FirebaseMessaging.instance.getInitialMessage();
        if (initial != null && initial.data.isNotEmpty) {
          data = Map<String, dynamic>.from(initial.data);
          dataSource = 'getInitialMessage';
        }
      } catch (e) {}
    }

    debugPrint('🔍 [FCM] tap data source: $dataSource, type: ${data?['type']}, data: $data');

    if (data == null || data.isEmpty) {
      debugPrint('🚫 [FCM] no data — skipping navigation');
      return;
    }

    try {
      _handleNavigation(data);
    } catch (e) {
      debugPrint('❌ [FCM] _handleNavigation error: $e');
    }
  }

  /// 🗺️ Handle navigation based on notification type (when opened via FCM listeners)
  static void _handleMessageNavigation(RemoteMessage message) {
    debugPrint('📬 [FCM] onMessageOpenedApp: type=${message.data['type']}, data=${message.data}');
    // merge message.data and message.notification if needed
    final payload = <String, dynamic>{};
    if (message.data.isNotEmpty) {
      try {
        payload.addAll(Map<String, dynamic>.from(message.data));
      } catch (_) {}
    }
    // prefer data keys; only add notification fields if missing
    if (message.notification != null) {
      final n = message.notification!;
      if (!payload.containsKey('title') && n.title != null) {
        payload['title'] = n.title;
      }
      if (!payload.containsKey('body') && n.body != null) {
        payload['body'] = n.body;
      }
    }
    _handleNavigation(payload);
  }

  static void _handleNavigation(Map<String, dynamic> data) {
    final type = data['type'];
    debugPrint('🗺️ [FCM] _handleNavigation: type=$type, isPaymentOpen=${RideCompletePaymentScreen.isOpen}');

    if (type == 'completed') {
      if (Get.isBottomSheetOpen == true) Get.back();
      // If payment screen is still open, the ride just completed — let it handle navigation.
      // If it's not open, the user already handled payment, so just go home.
      if (RideCompletePaymentScreen.isOpen) return;
      Get.offAll(BottomNavBarScreen(selectvihical: false));
    } else if (type == 'ride_started') {
      // Popup is already shown by driver_detail_screen.dart via socket event.
      // Only navigate to DriverStartrideScreen here.
      navigationKey.currentState?.push(MaterialPageRoute(
        builder: (_) => const DriverStartrideScreen(),
      ));
    } else if (type == 'destination_reached') {
      // handle if required
    } else if (type == 'ride_completed' || type == 'payment_required') {
      if (Get.isBottomSheetOpen == true) Get.back();
      // If payment screen is already open, do nothing — user is handling it.
      // If it's not open, the user already completed/dismissed payment (e.g. cash paid),
      // so just go home — the ride is done.
      if (RideCompletePaymentScreen.isOpen) return;
      Get.offAll(BottomNavBarScreen(selectvihical: false));
    } else if (type == 'chat' || type == 'message' || type == 'chat_message') {
      _openChatFlowFromNotification(data);
    } else if (type == 'route_deviation') {
      // Driver may be off-route. The same socket event also fires while the
      // app is foregrounded (driver_detail_screen.dart) — RouteDeviationDialog
      // is re-entrant-safe, so a duplicate trigger is harmless.
      _showRouteDeviationFromNotification(data);
    } else if (type == 'ride_cancelled' ||
        type == 'ride_cancelled_by_customer' ||
        type == 'cancelled') {
      // Driver cancelled the ride (or the customer cancelled from another
      // device). Send the user home — the active-ride screen is no longer
      // valid. The matching socket event (Vehicle_Accept_Cancel /
      // ride_cancelled) already does this in driver_detail_screen.dart,
      // but the socket path only fires when the app is foregrounded and
      // the listener is attached. When the cancellation arrives via FCM
      // tap (app backgrounded/killed), this branch handles it.
      if (Get.isBottomSheetOpen == true) Get.back();
      Get.offAll(() => BottomNavBarScreen(selectvihical: false));
    }
  }

  /// Opens the route-deviation bottom sheet from an FCM tap.
  /// Uses the global navigator key so the popup works on cold start
  /// (when the app was killed and Firebase opened it). The 400ms delay
  /// lets the first frame paint so MediaQuery/Overlay are available.
  static void _showRouteDeviationFromNotification(Map<String, dynamic> data) {
    Future.delayed(const Duration(milliseconds: 400), () {
      final liveCtx = navigationKey.currentContext;
      if (liveCtx == null) return;
      RouteDeviationDialog.show(
        liveCtx,
        supportPhone: (data['support_phone'] ?? '').toString(),
        supportEmail: (data['support_email'] ?? '').toString(),
        rideId: (data['ride_id'] ?? '').toString(),
      );
    });
  }

  /// Opens DriverDetailScreen (if not already on top) and then ChatScreen.
  /// Expects notification payload to include at least driver or request context.
  static void _openChatFlowFromNotification(Map<String, dynamic> data) {
    final nav = navigationKey.currentState;
    if (nav == null) return;

    final dId = (data['driver_id'] ?? data['d_id'] ?? '').toString();
    final reqId = (data['request_id'] ?? data['r_id'] ?? '').toString();
    final lat = double.tryParse(
          (data['lat'] ?? data['latitude'] ?? data['pick_lat'])?.toString() ??
              '0',
        ) ??
        0.0;
    final lng = double.tryParse(
          (data['lng'] ?? data['longitude'] ?? data['pick_lng'])?.toString() ??
              '0',
        ) ??
        0.0;

    // Store globals so DriverDetailScreen/ChatScreen use correct IDs
    if (dId.isNotEmpty) driver_id = dId;
    if (reqId.isNotEmpty) request_id = reqId;

    // If DriverDetailScreen is already open, use its bottom sheet so
    // the customer stays on the ride map (same as the socket path).
    if (driverDetailOpenChatSheet != null) {
      driverDetailOpenChatSheet!();
      return;
    }

    nav.push(MaterialPageRoute(
      builder: (_) => DriverDetailScreen(lat: lat, long: lng),
    ));

    // After the driver screen route is scheduled, queue chat bottom sheet
    // so it opens on top once the navigator has pushed.
    Future.delayed(const Duration(milliseconds: 500), () {
      driverDetailOpenChatSheet?.call();
    });
  }

  /// 🔑 Manage FCM Token
  Future<void> _initializeFCMToken() async {
    try {
      final token = await _messaging.getToken();

      if (token != null) {
        await AuthLocalStorage.saveFCMToken(token);
        await _sendTokenToServer(token);
      }
    } catch (e, _) {}
  }

  void _listenTokenRefresh() {
    _messaging.onTokenRefresh.listen((token) async {
      await AuthLocalStorage.saveFCMToken(token);
      await _sendTokenToServer(token);
    });
  }

  /// 🔗 Send token to your backend
  Future<void> _sendTokenToServer(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final uidData = prefs.getString("userLogin");

      if (uidData == null) {
        return;
      }

      decodeUid = jsonDecode(uidData);
      userId = decodeUid['id'];

      if (userId == null) {
        return;
      }

      final url = '${Config.imageurl}customer/update_fcm_token';
      final payload = {
        "uid": userId.toString(),
        "fcm_token": token,
        "platform": defaultTargetPlatform.name,
      };

      final response = await ApiHandler.post(
        url,
        context: null,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(payload),
        showErrorSnackbar: false,
        timeout: const Duration(seconds: 10),
      );

      debugPrint('📥 Response Body: ${response.rawBody}');

      if (response.success) {
        debugPrint('✅ Server Response: ${response.rawBody}');
      } else {
        debugPrint('⚠️ Response: ${response.rawBody}');
        await Future.delayed(const Duration(seconds: 3));
        await _retryTokenUpdate(token, url, payload);
      }
    } catch (e, _) {
      try {
        await Future.delayed(const Duration(seconds: 2));
        final url = '${Config.imageurl}customer/update_fcm_token';
        final payload = {
          "uid": userId?.toString() ?? '',
          "fcm_token": token,
          "platform": defaultTargetPlatform.name,
        };
        await _retryTokenUpdate(token, url, payload);
      } catch (retryError) {}
    }
  }

  /// 🔄 Retry sending token to server
  Future<void> _retryTokenUpdate(
      String token, String url, Map<String, dynamic> payload) async {
    try {
      final response = await ApiHandler.post(
        url,
        context: null,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(payload),
        showErrorSnackbar: false,
        timeout: const Duration(seconds: 10),
      );

      debugPrint('📥 Retry Response Body: ${response.rawBody}');
    } catch (e) {}
  }

  /// 🚪 Handle logout cleanup
  Future<void> handleLogout() async {
    try {
      await FirebaseMessaging.instance.deleteToken();
      await AuthLocalStorage.removeFCMToken();
    } catch (e) {}
  }
}
