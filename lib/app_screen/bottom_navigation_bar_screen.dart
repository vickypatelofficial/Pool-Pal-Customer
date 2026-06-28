import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:poolpal/common_code/config.dart';
import 'package:provider/provider.dart';
import 'package:poolpal/api_code_goods/notification_service.dart' show NotificationService;
import 'package:shared_preferences/shared_preferences.dart';

/// SCREENS
import 'package:poolpal/api_code/upcoming_request_controller.dart';
import 'package:poolpal/app_screen/home_screen.dart'
    show useridgloable, request_id, driver_id;
import 'package:poolpal/api_code/add_vehical_api_controller.dart'
    show AddVihicalCalculateController;
import 'package:poolpal/common_code/socket_service.dart';
import 'package:poolpal/common_code/bottom_nav_provider.dart';
export 'package:poolpal/common_code/bottom_nav_provider.dart';
import 'package:poolpal/app_screen/services_home_screen.dart';
import 'package:poolpal/app_screen/activity_screen.dart';
import 'package:poolpal/app_screen/top_up_screen.dart';
import 'package:poolpal/app_screen/account_screen.dart';
import 'package:poolpal/common_code/common_flow_screen.dart'
    show GlobalDriverAcceptClass, isDriverDetailScreenOpen;
import 'package:poolpal/api_code/vihical_driver_detail_api_controller.dart';
import 'package:poolpal/app_screen/driver_detail_screen.dart'
    show navigateAfterDriverCancel, isCancelledStatus;
import 'package:poolpal/common_code/active_ride_sheet.dart';
import 'package:poolpal/app_screen/dosti/dosti_live_track_screen.dart';
import 'package:poolpal/common_code/dosti_active_banner.dart';
import 'package:poolpal/utills/api_handler.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:app_update_pilot/app_update_pilot.dart';
import 'package:url_launcher/url_launcher.dart';

/// The last request_id for which we auto-navigated to DriverDetailScreen.
/// File-level (not per-State) because many flows do
/// `Get.offAll(() => BottomNavBarScreen(...))`, which rebuilds the State —
/// if this lived on the State, every rebuild would forget the user already
/// dismissed this ride and auto-push DriverDetailScreen again, trapping the
/// user on the detail screen.
///
/// Cleared when the ride leaves the upcoming list (completed/cancelled) or
/// when the user logs out. We also allow it to be overridden when a new
/// acceptvehrequest event arrives with a different request_id.
String? _autoOpenedRequestIdOnce;

/// Called when the user explicitly dismisses DriverDetailScreen (back button)
/// so a subsequent `_checkActiveRideOnLaunch` — triggered by yet another
/// `Get.offAll(BottomNavBarScreen())` — doesn't immediately push it back.
void markDriverDetailScreenDismissedByUser(String requestId) {
  _autoOpenedRequestIdOnce = requestId;
}

class BottomNavBarScreen extends StatefulWidget {
  BottomNavBarScreen({super.key, this.selectvihical, this.initialIndex});
  final bool? selectvihical;
  final int? initialIndex;

  @override
  State<BottomNavBarScreen> createState() => _BottomNavBarScreenState();
}

class _BottomNavBarScreenState extends State<BottomNavBarScreen>
    with WidgetsBindingObserver {
  final UpcomingRequestController _upcomingCtrl =
      Get.find<UpcomingRequestController>();

  int _lastNavIndex = 0;
  BottomNavProvider? _navProvider;

  @override
  void initState() {
    super.initState();
    // When BottomNavBarScreen initialises, DriverDetailScreen is never on the
    // stack — reset the flag so a stuck-true value doesn't block upcoming card taps.
    isDriverDetailScreenOpen = false;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _navProvider = context.read<BottomNavProvider>();
      _navProvider!.changeIndex(widget.initialIndex ?? 0);
      _navProvider!.addListener(_onTabChanged);
      _fetchUpcoming().then((_) {
        _registerSocketListeners();
      });
      _checkForUpdate();
      // If POST_NOTIFICATIONS was permanently denied during the cold-start
      // request, pop a recovery dialog with an Open-Settings CTA so the
      // user can re-enable without hunting through OS settings.
      if (NotificationService.shouldShowNotificationSettingsPrompt) {
        NotificationService.consumeNotificationSettingsPrompt();
        _showEnableNotificationsDialog();
      }
    });
    // The shared health monitor in socket_service.dart handles keepalive/rejoin.
    // No second timer needed here.
    startSocketHealthMonitor();
  }

  /// Recovery dialog shown when Android has permanently denied
  /// POST_NOTIFICATIONS — the system will no longer pop the request
  /// itself, so we have to send the user into Settings manually.
  void _showEnableNotificationsDialog() {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Enable Notifications',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        content: Text(
          'PoolPal needs notification permission to alert you about driver '
          'updates, ride status, and offers. Without this you will miss '
          'important booking updates.',
          style: TextStyle(fontSize: 14, color: Colors.grey[700]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Later', style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await NotificationService.openNotificationSettings();
            },
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
            ),
            child: const Text(
              'Open Settings',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _onTabChanged() {
    if (!mounted) return;
    final idx = _navProvider?.currentIndex ?? 0;
    // Refresh upcoming only when switching back to the Home tab
    if (_lastNavIndex != 0 && idx == 0) {
      _fetchUpcoming();
    }
    _lastNavIndex = idx;
  }

  Future<void> _checkForUpdate() async {
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;

    final status = await AppUpdatePilot.checkForUpdate(
      config: UpdateConfig(
        checkStore: true,
        urgency: UpdateUrgency.recommended, 
        remoteConfigUrl: "${Config.baseurl}remote-config",
      ),
    );

    if (!mounted) return;

    if (status.isMaintenanceMode) {
      AppUpdatePilot.showMaintenanceWall(context, status);
      return;
    }

    if (status.isForceUpdate) {
      AppUpdatePilot.showForceUpdateWall(context, status);
      return;
    }

    if (status.shouldShowPrompt) {
      final result = await showModalBottomSheet<UpdateAction>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _UpdatePromptSheet(status: status),
      );

      if (result == UpdateAction.skipped && status.latestVersion != null) {
        await AppUpdatePilot.skipVersion(status.latestVersion!);
      } else if (result == UpdateAction.remindLater) {
        await AppUpdatePilot.remindLater();
      }
    }
  }

  Future<void> _fetchUpcoming() async {
    var uid = useridgloable?.toString() ?? '';
    if (uid.isEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString('userLogin');
        if (raw != null && raw.isNotEmpty) {
          final decoded = jsonDecode(raw);
          uid = decoded['id']?.toString() ?? '';
          if (uid.isNotEmpty) useridgloable = decoded['id'];
        }
      } catch (_) {}
    }
    if (uid.isEmpty) return;
    _upcomingCtrl.upcomingRequestApi(uid: uid);
    _restoreDostiActiveBanner(uid);
  }

  Future<void> _restoreDostiActiveBanner(String customerId) async {
    if (DostiActiveRideState().hasActiveRide) return;
    final url = Uri.parse('http://13.63.83.160/dosti/active_ride')
        .replace(queryParameters: {'customer_id': customerId})
        .toString();
    final res = await ApiHandler.get(
      url,
      context: null,
      showErrorSnackbar: false,
      timeout: const Duration(seconds: 10),
    );
    if (!mounted) return;
    if (res.success) {
      final ride = res.dataAsMap?['active_ride'];
      if (ride is Map<String, dynamic>) {
        DostiActiveRideState().setRide(ride);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      appInForeground = true;
      if (socketInitialized && !socket.connected) {
        try {
          socket.connect();
        } catch (_) {}
      }
      // Refresh upcoming rides whenever the app comes back to the foreground
      // so the card reflects the latest status from the backend.
      _fetchUpcoming();
      // Also check if a ride that was active before backgrounding got
      // cancelled by the driver while we were away — even if the user is on
      // a different screen than DriverDetailScreen, the cancel-retry must
      // still fire so they don't end up looking at a stale map.
      _checkForOfflineDriverCancel();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      appInForeground = false;
    }
  }

  // Per-request memoization: skip re-querying a request_id we already
  // confirmed as cancelled. Otherwise resume can be triggered multiple times
  // in quick succession on some devices and we'd dispatch the navigation
  // repeatedly.
  String? _lastResumeCheckedRequestId;

  // App-wide resume cancel detector. Runs whenever the customer app returns
  // to the foreground. If there's a known active request (request_id is set)
  // and the backend says it was cancelled by the driver (status='4' or '9'),
  // re-route to the vehicle picker so the user can retry — matching the
  // cancel-retry feature behaviour from DriverDetailScreen but at the app
  // level so it works no matter which screen is on top.
  Future<void> _checkForOfflineDriverCancel() async {
    if (request_id.isEmpty) {
      debugPrint('🟠 [CancelRetry] resume-check: no request_id — skipping');
      return;
    }
    if (_lastResumeCheckedRequestId == request_id) {
      debugPrint('🟠 [CancelRetry] resume-check: already checked $request_id — skipping');
      return;
    }
    final uid = useridgloable?.toString() ?? '';
    if (uid.isEmpty) {
      debugPrint('🟠 [CancelRetry] resume-check: no uid — skipping');
      return;
    }
    debugPrint('🟠 [CancelRetry] resume-check: probing request_id=$request_id '
        'driver_id=$driver_id');
    _lastResumeCheckedRequestId = request_id;
    try {
      final ctrl = Get.isRegistered<VihicalDriverDetailApiController>()
          ? Get.find<VihicalDriverDetailApiController>()
          : Get.put(VihicalDriverDetailApiController());
      final result = await ctrl.vihicaldriverdetailapi(
        context: context,
        uid: uid,
        d_id: driver_id,
        request_id: request_id,
      );
      if (!mounted) return;
      if (result == null) {
        debugPrint('🟠 [CancelRetry] resume-check: API returned null — skipping');
        return;
      }
      // Result=false with "not found" → cart row gone AND no order row;
      // typically status was reset to '0' or the request was deleted.
      // Result=true with status in {4,9} is the normal cancelled signal
      // (the order row written by the driver-cancel handler).
      if (result['Result'] != true) {
        final msg = result['message']?.toString().toLowerCase() ?? '';
        final rideGone = msg.contains('not found') ||
            msg.contains('no active') ||
            msg.contains('invalid request');
        debugPrint('🟠 [CancelRetry] resume-check: Result=false msg="$msg" '
            'rideGone=$rideGone');
        if (rideGone) {
          debugPrint('🟠 [CancelRetry] resume-check: invoking navigateAfterDriverCancel');
          navigateAfterDriverCancel();
        }
        return;
      }
      final status = result['accepted_d_detail']?['status']?.toString() ?? '';
      debugPrint('🟠 [CancelRetry] resume-check: Result=true status="$status"');
      if (isCancelledStatus(status)) {
        debugPrint('🟠 [CancelRetry] resume-check: cancelled status — '
            'invoking navigateAfterDriverCancel');
        try {
          _upcomingCtrl.allRequestDataModelupcoming.value = null;
        } catch (_) {}
        navigateAfterDriverCancel();
      }
    } catch (e) {
      debugPrint('🟠 [CancelRetry] resume-check exception: $e');
    }
  }

  /// Push DostiLiveTrackScreen with args sourced from a `dosti_ride_started`
  /// payload — mirrors the navigation done by DostiActiveBanner's onTap.
  void _autoOpenDostiLiveTrack(Map<String, dynamic> ride) {
    if (!mounted) return;
    final rideId = int.tryParse(ride['ride_id']?.toString() ?? '0') ?? 0;
    final bookingId = int.tryParse(ride['booking_id']?.toString() ?? '0') ?? 0;
    if (rideId == 0 || bookingId == 0) return;
    final pLat = double.tryParse(
        '${ride['boarding_lat'] ?? ride['pickup_lat'] ?? ''}');
    final pLng = double.tryParse(
        '${ride['boarding_lng'] ?? ride['pickup_lng'] ?? ''}');
    final dLat = double.tryParse(
        '${ride['alighting_lat'] ?? ride['drop_lat'] ?? ''}');
    final dLng = double.tryParse(
        '${ride['alighting_lng'] ?? ride['drop_lng'] ?? ''}');
    final pAddr =
        (ride['boarding_address'] ?? ride['pickup_address'])?.toString() ?? '';
    final dAddr =
        (ride['alighting_address'] ?? ride['drop_address'])?.toString() ?? '';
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
          rideId: rideId,
          bookingId: bookingId,
          customerId:
              int.tryParse(ride['customer_id']?.toString() ?? '0') ?? 0,
          driverName: ride['driver_name']?.toString() ?? 'Driver',
          driverPhone: ride['driver_phone']?.toString() ?? '',
          driverPhoto: ride['driver_photo']?.toString() ?? '',
          vehicleImageUrl: ride['map_img']?.toString() ?? '',
          vehicleTypeName: ride['vehicle_type_name']?.toString() ?? '',
          vehicle: ride['vehicle']?.toString() ?? '',
          otp: ride['otp']?.toString() ?? '----',
          pickupLat: pLat,
          pickupLng: pLng,
          dropLat: dLat,
          dropLng: dLng,
          pickupAddress: pAddr,
          dropAddress: dAddr,
          waypoints: coPickups,
        ),
      ),
    );
  }

  void _registerSocketListeners() {
    final uid = useridgloable?.toString() ?? '';
    if (uid.isEmpty) return;

    // ── Dosti booking status events ──────────────────────────────────────────
    socket.off('dosti_booking_confirmed');
    socket.on('dosti_booking_confirmed', (data) {
      if (!mounted || data == null) return;
      final customerName = data['customer_name']?.toString() ?? '';
      final selfId = uid;
      // Only handle events for this customer
      final cId = data['customer_id']?.toString() ?? '';
      if (cId != selfId) return;
      final seats = data['seats']?.toString() ?? '1';
      final from = (data['from_address']?.toString() ?? '').split(',').first;
      final to = (data['to_address']?.toString() ?? '').split(',').first;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          'Your booking of $seats seat${seats == '1' ? '' : 's'} on $from → $to has been confirmed!',
          style: TextStyle(fontFamily: AppFonts.fontFamily, fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF34C759),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ));
      _upcomingCtrl.upcomingRequestApi(uid: uid);
    });

    socket.off('dosti_booking_rejected');
    socket.on('dosti_booking_rejected', (data) {
      if (!mounted || data == null) return;
      final cId = data['customer_id']?.toString() ?? '';
      if (cId != uid) return;
      final from = (data['from_address']?.toString() ?? '').split(',').first;
      final to = (data['to_address']?.toString() ?? '').split(',').first;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          'Your booking on $from → $to was not accepted by the driver.',
          style: TextStyle(fontFamily: AppFonts.fontFamily, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ));
    });

    socket.off('dosti_booking_cancelled');
    socket.on('dosti_booking_cancelled', (data) {
      if (!mounted || data == null) return;
      final cId = data['customer_id']?.toString() ?? '';
      if (cId != uid) return;
      final from = (data['from_address']?.toString() ?? '').split(',').first;
      final to = (data['to_address']?.toString() ?? '').split(',').first;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          'Your booking on $from → $to has been cancelled.',
          style: TextStyle(fontFamily: AppFonts.fontFamily, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.orange.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ));
    });

    socket.off('dosti_pickup_offer_accepted');
    socket.on('dosti_pickup_offer_accepted', (data) {
      if (!mounted || data == null) return;
      final cId = data['customer_id']?.toString() ?? '';
      if (cId != uid) return;
      final amount = data['pickup_offer_amount']?.toString() ?? '';
      final address = (data['pickup_address']?.toString() ?? '').split(',').first;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          'Driver accepted your door pickup at $address (+₹$amount).',
          style: TextStyle(fontFamily: AppFonts.fontFamily, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ));
    });

    // ── Dosti live ride events ────────────────────────────────────────────────
    socket.off('dosti_ride_started');
    socket.on('dosti_ride_started', (data) {
      if (!mounted || data == null) return;
      final map = Map<String, dynamic>.from(data as Map);
      // Store in global state so banner + live track screen can use it
      DostiActiveRideState().setRide(map);

      // Auto-open the live tracking screen so the customer sees the driver's
      // vehicle moving in real time instead of needing to manually tap the
      // banner. Skip if it's already on screen to avoid a duplicate push.
      if (!DostiActiveRideState().liveScreenOpen) {
        _autoOpenDostiLiveTrack(map);
      }

      // Notify the customer with a prominent snackbar
      final driverName = map['driver_name']?.toString() ?? 'Driver';
      final otp = map['otp']?.toString() ?? '';
      final from = (map['pickup_address']?.toString() ?? '').split(',').first;
      final to = (map['drop_address']?.toString() ?? '').split(',').first;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ride Started!',
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$driverName is on the way${from.isNotEmpty ? ' — $from → $to' : ''}',
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 12,
              ),
            ),
            if (otp.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Your boarding OTP: $otp',
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  letterSpacing: 2,
                ),
              ),
            ],
          ],
        ),
        backgroundColor: const Color(0xFFF47024),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ));

      // Refresh upcoming rides so the list reflects the started status
      _upcomingCtrl.upcomingRequestApi(uid: uid);
    });

    socket.off('dosti_ride_completed');
    socket.on('dosti_ride_completed', (data) {
      if (!mounted) return;
      DostiActiveRideState().clearRide();
    });

    socket.off('dosti_passenger_dropped_nav');
    socket.on('dosti_passenger_dropped', (data) {
      if (!mounted || data == null) return;
      // When dropped, clear the banner — live track screen handles its own dialog
      DostiActiveRideState().clearRide();
    });

    socket.off('dosti_pickup_offer_declined');
    socket.on('dosti_pickup_offer_declined', (data) {
      if (!mounted || data == null) return;
      final cId = data['customer_id']?.toString() ?? '';
      if (cId != uid) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          'Driver declined your door pickup request.',
          style: TextStyle(fontFamily: AppFonts.fontFamily, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.orange.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ));
    });
    // ────────────────────────────────────────────────────────────────────────

    // Remove stale before re-adding
    socket.off('acceptvehrequest$uid');

    // Driver cancelled active ride while customer is on home screen
    socket.off('Vehicle_Accept_Cancel$uid');
    socket.on('Vehicle_Accept_Cancel$uid', (data) {
      if (!mounted) return;
      debugPrint('[socket] Vehicle_Accept_Cancel received on home — refreshing upcoming');
      _upcomingCtrl.forceRefresh(uid: uid);
    });

    socket.on('acceptvehrequest$uid', (data) {
      if (!mounted) return;
      if (data == null) return;

      final cId = data['c_id']?.toString() ?? '';
      if (!cId.contains(uid)) return;

      // Don't re-push DriverDetailScreen if it's already on top.
      if (isDriverDetailScreenOpen) {
        debugPrint(
            '[socket] acceptvehrequest ignored — DriverDetailScreen already open');
        return;
      }

      final incomingRequestId = data['request_id']?.toString() ?? '';

      // Ignore replayed/stale events for a ride the user has already
      // auto-navigated to (and potentially popped back out of). A fresh
      // acceptance is characterised by a NEW request_id — if it matches the
      // last one we opened, treat it as a replay and don't yank the user
      // back into the detail screen.
      if (incomingRequestId.isNotEmpty &&
          incomingRequestId == _autoOpenedRequestIdOnce) {
        debugPrint(
            '[socket] acceptvehrequest ignored — replay for request_id=$incomingRequestId');
        return;
      }

      request_id = incomingRequestId;
      driver_id = data['uid']?.toString() ?? '';

      final addCtrl = Get.find<AddVihicalCalculateController>();
      final reqId =
          addCtrl.addVihicalCalculateModel?.id?.toString().isNotEmpty == true
              ? addCtrl.addVihicalCalculateModel!.id.toString()
              : request_id;

      _autoOpenedRequestIdOnce = reqId;

      // Fresh driver acceptance → show the "Ride Confirmed" popup, then
      // push DriverDetailScreen. skipGetBack: false enables the popup flow
      // inside driverdetailfunction.
      Get.find<GlobalDriverAcceptClass>().driverdetailfunction(
        context: context,
        lat: 0,
        long: 0,
        d_id: driver_id,
        request_id: reqId,
        skipGetBack: false,
      );

      // Refresh upcoming widget
      _upcomingCtrl.upcomingRequestApi(uid: uid);
    });
  }

  @override
  void dispose() {
    _navProvider?.removeListener(_onTabChanged);
    WidgetsBinding.instance.removeObserver(this);
    socket.off('Vehicle_Accept_Cancel${useridgloable ?? ''}');
    socket.off('acceptvehrequest${useridgloable ?? ''}');
    socket.off('dosti_booking_confirmed');
    socket.off('dosti_booking_rejected');
    socket.off('dosti_booking_cancelled');
    socket.off('dosti_pickup_offer_accepted');
    socket.off('dosti_pickup_offer_declined');
    socket.off('dosti_ride_started');
    socket.off('dosti_ride_completed');
    socket.off('dosti_passenger_dropped_nav');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<BottomNavProvider>();

    final List<Widget> screens = [
      const ServicesHomeScreen(),
      TripHistoryScreen(),
      const TopUpScreen(),
      AccountScreen(),
    ];

    final List<String> labels = ["Home", "Activity", "Wallet", "Account"];

    final List<String> icons = [
      "assets/images/home.png",
      "assets/images/activity.png",
      "assets/images/wallet.png",
      "assets/images/account.png",
    ];

    // The taxi active-ride card is now a draggable bottom sheet anchored to
    // the body Stack (snap points: peek / half / full). It replaces the old
    // fixed 78px banner that sat in the bottomNavigationBar column. Dosti
    // pool rides keep their original banner.
    final activeRideUid = useridgloable?.toString() ?? '';

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: nav.currentIndex,
            children: screens,
          ),
          if (activeRideUid.isNotEmpty)
            Positioned.fill(child: ActiveRideSheet(uid: activeRideUid)),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Dosti active ride banner — floats above the bottom nav.
          const DostiActiveBanner(),
          Container(
            padding: const EdgeInsets.only(top: 14, bottom: 6),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  blurRadius: 6,
                  color: Colors.black12,
                  offset: Offset(0, -3),
                )
              ],
            ),
            child: SafeArea(
              top: false,
              left: false,
              right: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(
                  labels.length,
                  (index) => _bottomItem(
                    context,
                    icon: icons[index],
                    label: labels[index],
                    index: index,
                    isActive: nav.currentIndex == index,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomItem(
    BuildContext context, {
    required String icon,
    required String label,
    required int index,
    required bool isActive,
  }) {
    return GestureDetector(
      onTap: () {
        // Close any open sheet/dialog first, but always change tab regardless
        if (Get.isBottomSheetOpen == true) Get.back();
        if (Get.isDialogOpen == true) Get.back();
        context.read<BottomNavProvider>().changeIndex(index);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            icon,
            height: 26,
            width: 26,
            color: isActive ? const Color(0xff2B2D42) : const Color(0xff9CA3AF),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              color:
                  isActive ? const Color(0xff2B2D42) : const Color(0xff9CA3AF),
              height: 1.02,
              letterSpacing: -0.55,
              fontFamily: AppFonts.fontFamily,
            ),
          ),
        ],
      ),
    );
  }
}

class _UpdatePromptSheet extends StatelessWidget {
  final UpdateStatus status;

  const _UpdatePromptSheet({required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Icon
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.rocket_launch_rounded,
                size: 28, color: colorScheme.primary),
          ),
          const SizedBox(height: 16),
          Text(
            'New Version Available',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${status.currentVersion}  →  ${status.latestVersion ?? "latest"}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (status.changelog != null) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Icon(Icons.auto_awesome_rounded,
                      size: 16, color: colorScheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    "What's New",
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 160),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:
                    colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: SingleChildScrollView(
                child: Text(
                  status.changelog!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ] else
            Text(
              'A better experience awaits. Update now to enjoy the latest features and improvements.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              onPressed: () async {
                Navigator.of(context).pop(UpdateAction.updated);
                final url = status.storeUrl;
                if (url != null) {
                  final uri = Uri.parse(url);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                }
              },
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Update Now'),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () =>
                    Navigator.of(context).pop(UpdateAction.skipped),
                style: TextButton.styleFrom(
                    foregroundColor: colorScheme.onSurfaceVariant),
                child: const Text('Skip Version'),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).pop(UpdateAction.remindLater),
                style: TextButton.styleFrom(
                    foregroundColor: colorScheme.onSurfaceVariant),
                child: const Text('Remind Me Later'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
