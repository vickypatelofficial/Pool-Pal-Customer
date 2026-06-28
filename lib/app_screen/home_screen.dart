// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';

import 'package:flutter/services.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:get/get_connect/http/src/utils/utils.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/api_code/upcoming_request_controller.dart';
import 'package:poolpal/api_code/vihical_calculate_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_calculate_api_controller.dart';
import 'package:poolpal/api_model/payment_api_model.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/goods_ride_options.dart';
import 'package:poolpal/app_screen/map_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/tip_controller.dart';
import 'package:poolpal/parcel_screens/add_receiver_details.dart';
import 'package:poolpal/parcel_screens/courier_home_screen.dart';
import 'package:poolpal/parcel_screens/parcel_home_screen.dart';

import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'dart:ui' as ui;
import '../api_code/add_vehical_api_controller.dart';
import '../api_code/cancel_rason_request_api_controller.dart';
import '../api_code/coupon_payment_api_contoller.dart';
import '../api_code/home_wallet_api_controller.dart';
import '../api_code/modual_calculate_api_controller.dart';
import '../api_code/vihical_driver_detail_api_controller.dart';
import '../common_code/colore_screen.dart';
import '../common_code/please_wait_widget.dart';
import '../common_code/common_flow_screen.dart';
import '../common_code/config.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:http/http.dart' as http;
import 'counter_bottom_sheet.dart';
import 'my_ride_screen.dart';

int midseconde = 0;
// int select = 0;
int select = -1;
double vihicalrice = 0.00;
double tipPrice = 0.00;
double totalkm = 0.00;
String tot_time = "";
String tot_hour = "";
// Live driver→pickup distance (km) and ETA (min) — updated on every V_Driver_Location tick
double driverToPickupKm = 0.0;
int driverToPickupMin = 0;
// Live driver→drop distance (km) and ETA (min) — updated once ride starts
double driverToDropKm = 0.0;
int driverToDropMin = 0;
String tot_secound = "";
String vihicalname = "";
String vihicalimage = "";
String vehicle_id = "";

String extratime = "";
// UTC timestamp when the driver arrived (from arrived_at_utc in socket/API).
// null means not set yet. Used to compute elapsed time precisely — no drift.
DateTime? arrivedAtUtc;
// Free wait window in seconds (from free_wait_seconds in socket/API).
int freeWaitSeconds = 60;
// Wait-charge rate in rupees per extra minute past the free window
// (from driver_wait_price in tbl_general_settings, sent via socket / API).
// 0 means unknown — UI hides the rate hint in that case.
double driverWaitPricePerMin = 0;
// Persists the current wait timer value across DriverDetailScreen navigations.
// -1 means not started yet (use extratime to initialise from scratch).
int waitTimerRemainingSeconds = -1;
// The request_id that waitTimerRemainingSeconds belongs to.
// If it doesn't match the current request_id the saved time is discarded.
String waitTimerRequestId = "";

String timeincressstatus = "";
String request_id = "";
String driver_id = "";
// Snapshot of driverId captured when the user taps a vehicle card.
// The homemap socket continuously re-fetches vihical_calculate and overwrites
// vihicalCalculateModel.driverId, so by the time the user taps "Book" the list
// may have shrunk (drivers going offline). We lock in the list at card-tap time
// and use this for addvihicalcalculateApi + socateempt instead.
List<int> _bookingDriverIds = [];
var useridgloable;
String paymentname = "";

bool loadertimer = false;

bool otpstatus = false;

// Set true by DriverDetailScreen when the driver cancels and we re-route the
// customer back to this screen. initState reads it once to auto-select the
// previously-chosen vehicle so the user only needs to tap "Book" to retry.
bool restartAfterDriverCancel = false;

class HomeScreen extends StatefulWidget {
  final double latpic;
  final double longpic;
  final double latdrop;
  final double longdrop;
  final List<PointLatLng> destinationlat;

  const HomeScreen(
      {super.key,
      required this.latpic,
      required this.longpic,
      required this.latdrop,
      required this.longdrop,
      required this.destinationlat});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  List<PointLatLng> _dropOffPoints = [];

  // Socate Code

  var decodeUid;
  // late IO.Socket socket;
  var currencyy;
  bool _homeSocketConnected = false;
  bool _fareBreakdownExpanded = false;
  bool _isDrawingRoute = false; // prevents concurrent/duplicate route draws

  // Polyline draw animation
  Timer? _routeAnimTimer;
  List<LatLng> _fullRouteCoords = [];

  // Sheet drag state
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  double _sheetSize = 0.48;

  // Bottom-sheet entry slide-up animation
  late AnimationController _sheetEntryCtrl;
  late Animation<double>
      _sheetEntryAnim; // 1.0 = fully off-screen, 0.0 = in place

  // Bottom-sheet nudge hint animation
  late AnimationController _nudgeCtrl;
  late Animation<double> _nudgeAnim;

  socketConnect() async {
    if (_homeSocketConnected) return;
    try {
      SharedPreferences preferences = await SharedPreferences.getInstance();
      var uid = preferences.getString("userLogin");
      preferences.getString("currenci");
      if (uid == null) return;
      decodeUid = jsonDecode(uid);
      currencyy = "₹";

      useridgloable = decodeUid['id'];
      parcel_useridgloable = decodeUid['id'];
      print("****home screen*****:--- ($useridgloable)");
      print("*********:--- ($currencyy)");

      setState(() {});

      _homeSocketConnected = true;
      await ensureCustomerSocketConnected();

      _connectSocket();
    } catch (e, stackTrace) {
      print('[socket] Error in socketConnect: $e');
      print('[socket] Error in socketConnect: $stackTrace');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Remove only the listeners this screen registered.
    // Do NOT call socket.dispose() — socket is a global owned by MapScreen.
    // Disposing it here kills it for MapScreen and causes double-disconnect.
    socket.off('homemap');
    // acceptvehrequest listener is owned by commonbottomsheetrequestsend — do not off() it here
    // Remove the global connect/disconnect/error listeners we added in _connectSocket
    socket.off('connect');
    socket.off('disconnect');
    socket.off('connect_error');
    _sheetController.dispose();
    _routeAnimTimer?.cancel();
    _sheetEntryCtrl.dispose();
    _nudgeCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Force map to redraw tiles after coming back from background
      if (mounted) {
        setState(() {});
        // Re-fit camera bounds — controller may have been invalidated
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _zoomToShowAllMarkersWithBottomPadding();
        });
      }
    }
  }

  _connectSocket() async {
    setState(() {
      // midseconde = modual_calculateController.modualCalculateApiModel!.caldriver![0].id!;
    });

    // Clear any previously stacked global listeners before adding ours.
    // socket.onConnect / onDisconnect ADD listeners — they never replace,
    // so navigating back to this screen would stack duplicates.
    socket.off('connect');
    socket.off('disconnect');
    socket.off('connect_error');

    socket.onConnect((data) =>
        print('[socket] Connection established Connected home screen'));
    socket.onConnectError(
        (data) => print('[socket] Connect Error home screen: $data'));
    socket.onDisconnect(
        (data) => print('[socket] Socket.IO server disconnected home screen'));

    // Skip vehicle_calculate on startup — midseconde is 0 until the user taps
    // a vehicle card. Calling with mid=0 returns no drivers and needlessly
    // blocks the Book button (which checks vihicalCalculateController.isLoading).

    socket.on('homemap', (homemap) {
      print("++++++ // ++++ :---  $homemap");
      print("Vehicle is of type: ${homemap.runtimeType}");
      print("Vehicle keys: ${homemap.keys}");
      print("++++stutus+++:-- : ${homemap.keys}");

      // Only refresh driver markers if the user has already selected a vehicle
      if (midseconde == 0) return;

      vihicallocationsbiddingoff.clear();
      _iconPathsbiddingoff.clear();
      vihicalCalculateController
          .vihicalcalculateApi(
              uid: useridgloable.toString(),
              mid: "$midseconde",
              pickup_lat_lon: "$latitudepick,$longitudepick",
              drop_lat_lon: "$latitudedrop,$longitudedrop",
              drop_lat_lon_list: onlypass)
          .then(
        (value) {
          if (value != null && value["tot_km"] != null) {
            totalkm = double.tryParse(value["tot_km"].toString()) ?? totalkm;
          }
          for (int i = 0;
              i <
                  vihicalCalculateController
                      .vihicalCalculateModel!.caldriver!.length;
              i++) {
            vihicallocationsbiddingoff.add(LatLng(
                double.parse(vihicalCalculateController
                    .vihicalCalculateModel!.caldriver![i].latitude!),
                double.parse(vihicalCalculateController
                    .vihicalCalculateModel!.caldriver![i].longitude!)));
            _iconPathsbiddingoff.add(
                "${vihicalCalculateController.vihicalCalculateModel!.caldriver![i].image}");
          }
          _addMarkers();
        },
      );
    });

    // acceptvehrequest is handled by the canonical listener registered in
    // commonbottomsheetrequestsend (common_flow_screen.dart). Do NOT add a
    // second listener here — it would fire twice and call socket.close()
    // before navigation completes.
  }

  socateempt() async {
    // Ensure socket is alive — it may have been disposed after a previous ride
    await ensureCustomerSocketConnected();
    // Small delay to allow join_customer_room to be processed by server
    // before the vehiclerequest event fires.
    if (!socket.connected) {
      await Future.delayed(const Duration(milliseconds: 500));
    }
    final payload = {
      'requestid': addVihicalCalculateController.addVihicalCalculateModel!.id,
      'driverid': _bookingDriverIds.isNotEmpty
          ? _bookingDriverIds
          : vihicalCalculateController.vihicalCalculateModel!.driverId,
      'c_id': useridgloable,
    };
    print('[socket] emitting vehiclerequest: $payload');
    socket.emit('vehiclerequest', payload);
  }

  String themeForMap = "";

  mapThemeStyle({required context}) {
    final styleAsset = darkMode == true
        ? "assets/dark_mode_style.json"
        : "assets/light_mode_style.json";
    DefaultAssetBundle.of(context).loadString(styleAsset).then((value) {
      setState(() {
        themeForMap = value;
        // Re-apply style if map controller already exists
        try {
          mapController?.setMapStyle(value);
        } catch (_) {}
      });
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sheetController.addListener(() {
      if (_sheetController.isAttached) {
        setState(() => _sheetSize = _sheetController.size);
      }
    });

    // Sheet entry: translate from fully below screen → in place
    _sheetEntryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _sheetEntryAnim = CurvedAnimation(
      parent: _sheetEntryCtrl,
      curve: Curves.easeOutCubic,
    );
    // Small delay so the map renders first
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _sheetEntryCtrl.forward();
    });

    // Nudge animation: bobs up 8 px, 3 times, after a short delay, then stops
    _nudgeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _nudgeAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _nudgeCtrl, curve: Curves.easeInOut));

    // Start after 800 ms so map/sheet are settled, repeat 3 times then stop
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      int count = 0;
      _nudgeCtrl.addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          count++;
          if (count < 3) {
            _nudgeCtrl.forward(from: 0.0);
          }
        }
      });
      _nudgeCtrl.forward();
    });

    // getdata();
    debugPrint('🟠 [CancelRetry] HomeScreen.initState '
        'restartAfterDriverCancel=$restartAfterDriverCancel midseconde=$midseconde');
    if (restartAfterDriverCancel) {
      // Driver cancelled — don't auto-select vehicle. Force user to tap
      // a vehicle card so vihicalcalculateApi runs and fetches FRESH
      // driver IDs. Without this, _bookingDriverIds is empty and the
      // backend receives no driver list, breaking the notification.
      select = -1;
      vihicalname = "";
      restartAfterDriverCancel = false;
    } else {
      select = -1;
      vihicalname = "";
    }
    _bookingDriverIds = [];
    mapThemeStyle(context: context);

    setState(() {});
    // midseconde = modual_calculateController.modualCalculateApiModel!.caldriver![0].id!;

    socketConnect();

    // midseconde = modual_calculateController.modualCalculateApiModel!.caldriver![0].id!;

    _dropOffPoints = [];
    // _pickupPoint = LatLng(widget.latpic, widget.longpic);
    // _dropPoint = LatLng(widget.latdrop, widget.longdrop);
    _dropOffPoints = widget.destinationlat;
    print("****////***:-----  $_dropOffPoints");

    /// origin marker
    _addMarker(LatLng(widget.latpic, widget.longpic), "origin",
        BitmapDescriptor.defaultMarker);

    /// destination marker
    _addMarker2(LatLng(widget.latdrop, widget.longdrop), "destination",
        BitmapDescriptor.defaultMarkerWithHue(90));

    for (int a = 0; a < _dropOffPoints.length; a++) {
      _addMarker3("destination");
    }

    getDirections(
        lat1: PointLatLng(widget.latpic, widget.longpic),
        lat2: PointLatLng(widget.latdrop, widget.longdrop),
        dropOffPoints: _dropOffPoints);

    // _dropOffPoints.add(
    //   map{}
    // );

    // Load payment data and set default payment method
    if (paymentGetApiController.paymentgetwayapi != null &&
        paymentGetApiController.paymentgetwayapi!.paymentList != null &&
        paymentGetApiController.paymentgetwayapi!.paymentList!.isNotEmpty) {
      for (int i = 1;
          i < paymentGetApiController.paymentgetwayapi!.paymentList!.length;
          i++) {
        if (int.parse(paymentGetApiController.paymentgetwayapi!.defaultPayment
                .toString()) ==
            paymentGetApiController.paymentgetwayapi!.paymentList![i].id) {
          setState(() {
            payment =
                paymentGetApiController.paymentgetwayapi!.paymentList![i].id!;
            paymentname =
                paymentGetApiController.paymentgetwayapi!.paymentList![i].name!;
            print("+++++$payment");
            print("-----$i");
          });
        }
      }
    }

    print("1111/////1111:---  ${widget.latpic},${widget.longpic}");
    print("2222/////2222:---  ${widget.latdrop},${widget.longdrop}");
    print("3333/////3333:---  $onlypass");
    print("4444/////4444:---  $_dropOffPoints");

    print("()()()()() :---  ${picktitle == "" ? addresspickup : picktitle}");
    print("()()()()() :---  $picksubtitle");
    print("()()()()() :---  $droptitle");
    print("()()()()() :---  $dropsubtitle");
    print("()()()()() :---  $droptitlelist");
    setState(() {});

    // Always fetch fresh vehicle list here so HomeScreen is self-sufficient
    // regardless of which navigation path led to it.
    // socketConnect() is already called above; we just wait one frame so
    // useridgloable is populated before calling the API.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Wait for socketConnect (already running) to finish populating useridgloable.
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      modual_calculateController
          .modualcalculateApi(
        context: context,
        uid: useridgloable.toString(),
        mid: mid,
        mrole: mroal,
        pickup_lat_lon: "${widget.latpic},${widget.longpic}",
        drop_lat_lon: "${widget.latdrop},${widget.longdrop}",
        drop_lat_lon_list: onlypass,
      )
          .then((value) {
        final caldriver =
            modual_calculateController.modualCalculateApiModel?.caldriver;
        if (caldriver != null && caldriver.isNotEmpty && mounted) {
          setState(() {
            totalkm = double.tryParse(caldriver[0].dropKm?.toString() ?? '') ??
                totalkm;
            tot_time = caldriver[0].dropTime?.toString() ?? tot_time;
            tot_hour = caldriver[0].dropHour?.toString() ?? tot_hour;
            vihicalname = caldriver[0].name?.toString() ?? vihicalname;
            vihicalimage = caldriver[0].image?.toString() ?? vihicalimage;
            vehicle_id = caldriver[0].id?.toString() ?? vehicle_id;
          });
        }
      });
    });
  }

  GoogleMapController? mapController;

  Map<MarkerId, Marker> markers = {};
  // Set<Marker> markers = {};
  // Set<Marker> markers = Set();
  Map<PolylineId, Polyline> polylines = {};
  List<LatLng> polylineCoordinates = [];
  PolylinePoints polylinePoints = PolylinePoints();

  bool infoWindowShown = false; // flag

  void _onMapCreated(GoogleMapController controller) async {
    mapController = controller;

    await Future.delayed(const Duration(milliseconds: 500));

    _zoomToShowAllMarkersWithBottomPadding();
  }

  // Address labels above markers
  Offset? _pickupOverlayPosition;
  Offset? _dropOverlayPosition;

  Future<void> _updateMarkerScreenPositions() async {
    if (mapController == null) return;

    try {
      await Future.delayed(const Duration(milliseconds: 100));

      final pickupScreen = await mapController!.getScreenCoordinate(
        LatLng(latitudepick, longitudepick),
      );

      final dropScreen = await mapController!.getScreenCoordinate(
        LatLng(latitudedrop, longitudedrop),
      );

      if (!mounted) return;

      setState(() {
        // Position labels above markers
        _pickupOverlayPosition = Offset(
          pickupScreen.x.toDouble() - 80,
          pickupScreen.y.toDouble() - 100,
        );

        _dropOverlayPosition = Offset(
          dropScreen.x.toDouble() - 80,
          dropScreen.y.toDouble() - 100,
        );
      });
    } catch (_) {}
  }

  void _fitMapToMarkers() async {
    final points = <LatLng>[
      LatLng(widget.latpic, widget.longpic),
      LatLng(widget.latdrop, widget.longdrop),
      ..._dropOffPoints.map((e) => LatLng(e.latitude, e.longitude)),
      ...vihicallocationsbiddingoff,
    ];

    if (points.length < 2) {
      if (points.isNotEmpty) {
        mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(points.first, 16),
        );
      }
      return;
    }

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final p in points) {
      minLat = min(minLat, p.latitude);
      maxLat = max(maxLat, p.latitude);
      minLng = min(minLng, p.longitude);
      maxLng = max(maxLng, p.longitude);
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    _zoomToShowAllMarkersWithBottomPadding();
  }

// Alternative simpler approach if the above is too complex:
  void _zoomToShowAllMarkersWithBottomPadding() async {
    if (mapController == null) return;

    try {
      // Collect ALL visible points: markers + polyline coordinates.
      // This ensures the entire route path is visible, not just endpoints.
      final points = <LatLng>[
        LatLng(widget.latpic, widget.longpic),
        LatLng(widget.latdrop, widget.longdrop),
        ..._dropOffPoints.map((e) => LatLng(e.latitude, e.longitude)),
        ...polylineCoordinates, // include every point along the route
      ];

      if (points.isEmpty) return;

      if (points.length == 1) {
        await mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(points.first, 14.0),
        );
        return;
      }

      // Calculate bounds from all points
      double minLat = points.first.latitude;
      double maxLat = points.first.latitude;
      double minLng = points.first.longitude;
      double maxLng = points.first.longitude;

      for (final point in points) {
        minLat = min(minLat, point.latitude);
        maxLat = max(maxLat, point.latitude);
        minLng = min(minLng, point.longitude);
        maxLng = max(maxLng, point.longitude);
      }

      final bounds = LatLngBounds(
        southwest: LatLng(minLat, minLng),
        northeast: LatLng(maxLat, maxLng),
      );

      // The GoogleMap widget's `padding` property already accounts for the
      // bottom card and top bar, so newLatLngBounds respects the safe area.
      // We just need a small extra padding for visual breathing room.
      await mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 80),
      );
    } catch (e) {
      print("Error zooming to markers: $e");
      await _simpleZoomAndShiftUp();
    }
  }

// Simple reliable method
  Future<void> _simpleZoomAndShiftUp() async {
    if (mapController == null) return;

    try {
      // Calculate center between pickup and drop
      final centerLat = (widget.latpic + widget.latdrop) / 2;
      final centerLng = (widget.longpic + widget.longdrop) / 2;

      // Zoom level - start a bit zoomed in
      double zoomLevel = 15.0;

      // Calculate distance for better zoom
      final distance = _calculateDistance(
          widget.latpic, widget.longpic, widget.latdrop, widget.longdrop);

      if (distance > 1000) zoomLevel = 14.0;
      if (distance > 3000) zoomLevel = 13.0;
      if (distance > 5000) zoomLevel = 12.0;
      if (distance > 10000) zoomLevel = 11.0;

      // Apply zoom
      await mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(centerLat, centerLng), zoomLevel - 2),
      );

      // Wait for zoom to complete
      await Future.delayed(Duration(milliseconds: 300));

      // NOW shift UP for bottom card (height is 600)
      // Positive Y = shift UP, Negative Y = shift DOWN
      // Shift by ~45% of bottom card height to show both points above it
      const double bottomCardHeight = 600;
      const double shiftAmount = bottomCardHeight * 0.45; // 270
      await mapController!.animateCamera(
        CameraUpdate.scrollBy(0, shiftAmount),
      );

      // Wait for shift to complete
      await Future.delayed(Duration(milliseconds: 200));

      // Update address label positions after all animations complete
      await Future.delayed(Duration(milliseconds: 200));
      await _updateMarkerScreenPositions();
    } catch (e) {
      print("Simple zoom error: $e");
    }
  }

// Even simpler - just for initial load
  Future<void> _initialZoomSetup() async {
    if (mapController == null) return;

    // Get screen height
    final screenHeight = MediaQuery.of(context).size.height;

    // Calculate center
    final centerLat = (widget.latpic + widget.latdrop) / 2;
    final centerLng = (widget.longpic + widget.longdrop) / 2;

    // Initial zoom
    await mapController!.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(centerLat, centerLng), 14.0),
    );

    // Wait
    await Future.delayed(Duration(milliseconds: 400));

    // Shift up based on screen height
    // For ~440px bottom card, shift up ~1/3 of the card height
    final shiftAmount = screenHeight * 0.15; // ~150px on most devices

    await mapController!.animateCamera(
      CameraUpdate.scrollBy(0, shiftAmount),
    );

    // // Update marker positions
    // await Future.delayed(Duration(milliseconds: 300));
    // await _updat();
  }

// Fallback zoom method
  Future<void> _fallbackZoomWithShift() async {
    if (mapController == null) return;

    try {
      // Calculate center between pickup and drop
      final centerLat = (widget.latpic + widget.latdrop) / 2;
      final centerLng = (widget.longpic + widget.longdrop) / 2;

      // Calculate distance for zoom level
      final distance = _calculateDistance(
          widget.latpic, widget.longpic, widget.latdrop, widget.longdrop);

      // Adjust zoom based on distance
      double zoomLevel = _getZoomLevelForDistance(distance);

      // Apply initial zoom
      await mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(centerLat, centerLng), zoomLevel),
      );

      // Wait then shift view up for bottom card
      await Future.delayed(Duration(milliseconds: 300));

      // Shift up by ~100 pixels (adjust based on your bottom card height)
      await mapController!.animateCamera(
        CameraUpdate.scrollBy(0, 100), // Positive Y values shift UP
      );

      await Future.delayed(Duration(milliseconds: 200));
      // Update address label positions
      await _updateMarkerScreenPositions();
    } catch (e) {
      print("Fallback zoom error: $e");
    }
  }

  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const R = 6371000.0;
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) *
            cos(lat2 * pi / 180) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _getZoomLevelForDistance(double distance) {
    if (distance < 500) return 16.0;
    if (distance < 1000) return 15.0;
    if (distance < 3000) return 14.0;
    if (distance < 5000) return 13.0;
    if (distance < 10000) return 12.0;
    if (distance < 20000) return 11.0;
    return 10.0;
  }

  Widget _buildAddressLabel({
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      constraints: BoxConstraints(maxWidth: 160),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: Colors.black87,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle.isNotEmpty) ...[
            SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 10,
                color: Colors.grey[600],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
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

  /// Renders a marker icon with a label bubble above it.
  /// Rendered at 3× logical pixels so it stays crisp on high-DPI screens.
  Future<Uint8List> _buildLabeledMarkerIcon({
    required String label,
    required Color bubbleColor,
    required Color textColor,
  }) async {
    // All sizes are logical pixels; we scale the whole canvas by [dpr] so
    // the final PNG is sharp on high-density screens.
    const double dpr = 3.0;
    const double pinLogical = 14.0; // logical size of the pin dot
    const double maxLabelWidth = 160.0;
    const double fontSize = 10.0;
    const double paddingH = 7.0;
    const double paddingV = 4.0;
    const double radius = 6.0;
    const double tailH = 4.0;
    const double stemW = 1.5;
    const double stemH = 5.0;

    final displayLabel =
        label.length > 22 ? '${label.substring(0, 20)}…' : label;

    // ── 1. Measure text at logical size ────────────────────────────────
    final textPainter = TextPainter(
      text: TextSpan(
        text: displayLabel,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: textColor,
          letterSpacing: 0.1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxLabelWidth);

    final bubbleW = (textPainter.width + paddingH * 2)
        .clamp(52.0, maxLabelWidth + paddingH * 2);
    final bubbleH = textPainter.height + paddingV * 2;

    // Total logical canvas: bubble + tail + stem + pin circle
    final totalLogW = bubbleW;
    final totalLogH = bubbleH + tailH + stemH + pinLogical;

    // ── 2. Scale canvas by dpr ──────────────────────────────────────────
    final W = (totalLogW * dpr).ceil();
    final H = (totalLogH * dpr).ceil();

    final recorder = ui.PictureRecorder();
    final canvas =
        Canvas(recorder, Rect.fromLTWH(0, 0, W.toDouble(), H.toDouble()));
    canvas.scale(dpr, dpr);

    // ── 3. Drop shadow for bubble ──────────────────────────────────────
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(1.5, 2.0, bubbleW - 1.5, bubbleH),
        const Radius.circular(radius),
      ),
      Paint()
        ..color = Colors.black.withOpacity(0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // ── 4. Bubble fill ─────────────────────────────────────────────────
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, bubbleW, bubbleH),
        const Radius.circular(radius),
      ),
      Paint()..color = bubbleColor,
    );

    // ── 5. Tail triangle ───────────────────────────────────────────────
    final cx = bubbleW / 2;
    canvas.drawPath(
      Path()
        ..moveTo(cx - 5, bubbleH)
        ..lineTo(cx + 5, bubbleH)
        ..lineTo(cx, bubbleH + tailH)
        ..close(),
      Paint()..color = bubbleColor,
    );

    // ── 6. Stem ────────────────────────────────────────────────────────
    final stemTop = bubbleH + tailH;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - stemW / 2, stemTop, stemW, stemH),
        const Radius.circular(1),
      ),
      Paint()..color = bubbleColor.withOpacity(0.7),
    );

    // ── 7. Pin circle (drawn in code, no asset needed) ─────────────────
    final pinTop = stemTop + stemH;
    final pinCY = pinTop + pinLogical / 2;
    final pinCX = cx;
    final outerR = pinLogical / 2;
    final innerR = outerR * 0.42;

    // Outer glow
    canvas.drawCircle(
      Offset(pinCX, pinCY),
      outerR + 1,
      Paint()
        ..color = bubbleColor.withOpacity(0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    // White ring
    canvas.drawCircle(
        Offset(pinCX, pinCY), outerR, Paint()..color = Colors.white);
    // Coloured fill
    canvas.drawCircle(
        Offset(pinCX, pinCY), outerR - 1.5, Paint()..color = bubbleColor);
    // White centre dot
    canvas.drawCircle(
        Offset(pinCX, pinCY), innerR, Paint()..color = Colors.white);

    // ── 8. Label text ──────────────────────────────────────────────────
    textPainter.paint(
      canvas,
      Offset(
        (bubbleW - textPainter.width) / 2,
        (bubbleH - textPainter.height) / 2,
      ),
    );

    // ── 9. Encode ──────────────────────────────────────────────────────
    final picture = recorder.endRecording();
    final img = await picture.toImage(W, H);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  _addMarker(LatLng position, String id, BitmapDescriptor descriptor) async {
    final pickupDisplayText = pickupcontroller.text.isNotEmpty
        ? pickupcontroller.text
        : (picktitle.isNotEmpty ? picktitle : 'Pickup');

    final Uint8List markIcon = await _buildLabeledMarkerIcon(
      label: pickupDisplayText,
      bubbleColor: const Color(0xFFE7C334), // app gold
      textColor: const Color(0xFF1C1C1C), // dark text on gold
    );

    MarkerId markerId = MarkerId(id);
    Marker marker = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(markIcon),
      position: position,
      anchor: const Offset(0.5, 1.0),
    );

    markers[markerId] = marker;
    setState(() {});
  }

  void _navigateToEditScreen({
    required bool isPickup,
    required LatLng currentPosition,
    required String currentTitle,
    required String currentSubtitle,
  }) {
    // Navigate to your existing PickupDropPoint screen or create a new edit screen
    Get.to(
      () => PickupDropPoint(
        pagestate: false,
        bidding: '',
      ),
      transition: Transition.rightToLeft,
    );
  }

  Future _addMarker2(
      LatLng position, String id, BitmapDescriptor descriptor) async {
    final dropDisplayText = droptitle.isNotEmpty
        ? droptitle
        : (dropcontroller.text.isNotEmpty ? dropcontroller.text : 'Drop');

    final Uint8List markIcon = await _buildLabeledMarkerIcon(
      label: dropDisplayText,
      bubbleColor: const Color(0xFF1C1C1C), // app dark
      textColor: Colors.white,
    );

    MarkerId markerId = MarkerId(id);
    Marker marker = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(markIcon),
      position: position,
      anchor: const Offset(0.5, 1.0),
    );
    markers[markerId] = marker;
  }

  _addMarker3(String id) async {
    for (int a = 0; a < _dropOffPoints.length; a++) {
      final Uint8List markIcon = await getImages("assets/pickup.png", 80);
      MarkerId markerId = MarkerId(id[a]);

      // Assuming _dropOffPoints[a] is of type PointLatLng, convert it to LatLng
      LatLng position =
          LatLng(_dropOffPoints[a].latitude, _dropOffPoints[a].longitude);

      Marker marker = Marker(
        markerId: markerId,
        icon: BitmapDescriptor.fromBytes(markIcon),
        position: position,
        infoWindow: InfoWindow(
          title: listdrop[a]["title"] ?? "",
          snippet: listdrop[a]["subtitle"] ?? "",
        ),
        onTap: () {
          // Show info window when marker is tapped
          mapController?.showMarkerInfoWindow(markerId);
        },
      );

      markers[markerId] = marker;
    }
  }

  // Polyline layer IDs
  static const PolylineId _outlineId = PolylineId("poly_outline");
  static const PolylineId _baseId = PolylineId("poly_base");

  // Colours
  static const Color _outlineColor = Color(0xFF1557B0); // dark blue border
  static const Color _baseColor = Color(0xFF1A73E8); // solid blue

  // Widths
  static const int _outlineWidth = 6;
  static const int _baseWidth = 3;

  /// Animates the polyline drawing from start → end once, like a pen tracing
  /// the route. No worm/window — the revealed segment only grows forward.
  void addPolyLine(List<LatLng> coords) {
    _routeAnimTimer?.cancel();
    polylines.clear();
    setState(() {});

    if (coords.isEmpty) return;

    _fullRouteCoords = coords;

    // Target: reveal all points in ~600 ms regardless of route length.
    const int tickMs = 16; // ~62 fps
    const int durationMs = 600;
    final int totalTicks = (durationMs / tickMs).ceil();
    final double pointsPerTick = coords.length / totalTicks;

    double revealedF = 0.0;

    _routeAnimTimer = Timer.periodic(const Duration(milliseconds: tickMs), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }

      revealedF += pointsPerTick;
      final int revealed = revealedF.ceil().clamp(2, coords.length);

      final slice = coords.sublist(0, revealed);
      polylines[_outlineId] = Polyline(
        polylineId: _outlineId,
        color: _outlineColor,
        points: slice,
        width: _outlineWidth,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
        zIndex: 0,
      );
      polylines[_baseId] = Polyline(
        polylineId: _baseId,
        color: _baseColor,
        points: slice,
        width: _baseWidth,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
        zIndex: 1,
      );
      setState(() {});

      // Done — cancel timer, leave full polyline on screen.
      if (revealed >= coords.length) {
        t.cancel();
        _routeAnimTimer = null;
      }
    });
  }

  Future getDirections(
      {required PointLatLng lat1,
      required PointLatLng lat2,
      required List<PointLatLng> dropOffPoints}) async {
    // Drop concurrent calls — only one route draw at a time
    if (_isDrawingRoute) return;
    _isDrawingRoute = true;

    // Clear previous route immediately so the old polyline disappears
    polylineCoordinates.clear();
    polylines.clear();

    try {
      final List<LatLng> freshCoords = [];
      List<PointLatLng> allPoints = [lat1, lat2, ...dropOffPoints];

      for (int i = 0; i < allPoints.length - 1; i++) {
        PointLatLng point1 = allPoints[i];
        PointLatLng point2 = allPoints[i + 1];

        PolylineResult result = await polylinePoints.getRouteBetweenCoordinates(request: PolylineRequest(origin: point1, destination: point2, mode: TravelMode.driving), googleApiKey: Config.mapkey);

        if (result.points.isNotEmpty) {
          for (var point in result.points) {
            freshCoords.add(LatLng(point.latitude, point.longitude));
          }
        }
      }

      if (!mounted) return;
      polylineCoordinates = freshCoords;
      addPolyLine(polylineCoordinates);

      // Re-fit camera now that polyline points are available
      _zoomToShowAllMarkersWithBottomPadding();
    } finally {
      _isDrawingRoute = false;
    }
  }

  String mainAmount = "";
  bool light = true;

  Modual_CalculateController modual_calculateController =
      Get.put(Modual_CalculateController());
  VihicalCalculateController vihicalCalculateController =
      Get.put(VihicalCalculateController());
  AddVihicalCalculateController addVihicalCalculateController =
      Get.put(AddVihicalCalculateController());
  VihicalDriverDetailApiController vihicalDriverDetailApiController =
      Get.put(VihicalDriverDetailApiController());
  PaymentGetApiController paymentGetApiController =
      Get.put(PaymentGetApiController());
  CancelRasonRequestApiController cancelRasonRequestApiController =
      Get.put(CancelRasonRequestApiController());
  GlobalDriverAcceptClass globalDriverAcceptClass =
      Get.put(GlobalDriverAcceptClass());
  HomeWalletApiController homeWalletApiController =
      Get.put(HomeWalletApiController());

  ParcelCalculateApiController parcelCalculateApiController =
      Get.put(ParcelCalculateApiController());

  TipController tipController = Get.put(TipController());

  final List<String> _iconPathsbiddingoff = [];

  final List<LatLng> vihicallocationsbiddingoff = [];

  void _addMarkers() async {
    Future<BitmapDescriptor> loadIcon(String url) async {
      try {
        if (url.isEmpty || url.contains("undefined")) {
          // Fallback to a default icon if the URL is invalid
          return BitmapDescriptor.defaultMarker;
        }

        final http.Response response = await http.get(Uri.parse(url));
        if (response.statusCode == 200) {
          final Uint8List bytes = response.bodyBytes;

          // Decode image and resize it
          final ui.Codec codec = await ui.instantiateImageCodec(bytes,
              targetWidth: 80, targetHeight: 100);
          final ui.FrameInfo frameInfo = await codec.getNextFrame();
          final ByteData? byteData =
              await frameInfo.image.toByteData(format: ui.ImageByteFormat.png);

          return BitmapDescriptor.fromBytes(byteData!.buffer.asUint8List());
        } else {
          throw Exception('Failed to load image from $url');
        }
      } catch (e) {
        // Log the error and return a default icon
        print("Error loading icon from $url: $e");
        return BitmapDescriptor.defaultMarker;
      }
    }

    // Load all icons
    final List<BitmapDescriptor> _icons = await Future.wait(
      _iconPathsbiddingoff.map((path) => loadIcon(path)),
    );

    if (!mounted) return;
    setState(() {
      markers.clear();

      _addMarker(LatLng(widget.latpic, widget.longpic), "origin",
          BitmapDescriptor.defaultMarker);

      /// destination marker
      _addMarker2(LatLng(widget.latdrop, widget.longdrop), "destination",
          BitmapDescriptor.defaultMarkerWithHue(90));

      for (int a = 0; a < _dropOffPoints.length; a++) {
        _addMarker3("destination");
      }

      getDirections(
          lat1: PointLatLng(widget.latpic, widget.longpic),
          lat2: PointLatLng(widget.latdrop, widget.longdrop),
          dropOffPoints: _dropOffPoints);

      // Use minimum length to prevent index out of bounds
      final maxIndex = vihicallocationsbiddingoff.length < _icons.length
          ? vihicallocationsbiddingoff.length
          : _icons.length;

      for (var i = 0; i < maxIndex; i++) {
        final markerId = MarkerId('marker_$i');
        final marker = Marker(
          markerId: markerId,
          position: vihicallocationsbiddingoff[i],
          icon: _icons[i],
        );
        markers[markerId] = marker; // Add marker to the map
      }
    });
  }

  bool switchValue = false;
  int payment = 0;

  String selectedOption = "";
  String selectBoring = "";
  String mainamount = "";
  int couponAmt = 0;
  String couponId = "";
  List<bool> couponadd = [];
  String couponname = "";
  String paymentType = "Cash";

  ColorNotifier notifier = ColorNotifier();
  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    return WillPopScope(
      onWillPop: () async {
        return await Get.offAll(BottomNavBarScreen());
      },
      child: Scaffold(
        extendBody: true,
        backgroundColor: notifier.background,
        body: GetBuilder<Modual_CalculateController>(
          builder: (modual_calculateController) {
            if (modual_calculateController.isLoading) {
              return const Center(
                  child: PleaseWaitWidget(textColor: Colors.black87));
            }
            return Stack(
              children: [
                // ── Full-screen map ────────────────────────────────────
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.only(
                    // top: MediaQuery.of(context).padding.top ,
                    bottom: MediaQuery.of(context).size.height * _sheetSize,
                    // left: 16,
                    // right: 16,
                  ),
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: LatLng(
                        (widget.latpic + widget.latdrop) / 2,
                        (widget.longpic + widget.longdrop) / 2,
                      ),
                      zoom: 11.5,
                    ),
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top + 60,
                      left: 32,
                      right: 32,
                    ),
                    myLocationButtonEnabled: false,
                    tiltGesturesEnabled: true,
                    compassEnabled: false,
                    scrollGesturesEnabled: true,
                    zoomGesturesEnabled: true,
                    trafficEnabled: false,
                    onMapCreated: (controller) {
                      controller.setMapStyle(themeForMap);
                      _onMapCreated(controller);
                    },
                    markers: Set<Marker>.of(markers.values),
                    polylines: Set<Polyline>.of(polylines.values),
                  ),
                ),

                // ── Back button — floats above the bottom sheet top-left ──
                Positioned(
                  bottom: MediaQuery.of(context).size.height * _sheetSize + 12,
                  left: 16,
                  child: _buildTopRouteCard(notifier),
                ),

                // ── Draggable bottom sheet ─────────────────────────────
                AnimatedBuilder(
                  animation: _sheetEntryAnim,
                  builder: (_, child) => Transform.translate(
                    // slides from 100% screen height down to 0
                    offset: Offset(
                      0,
                      MediaQuery.of(context).size.height *
                          (1.0 - _sheetEntryAnim.value),
                    ),
                    child: child,
                  ),
                  child: DraggableScrollableSheet(
                    controller: _sheetController,
                    initialChildSize: 0.48,
                    minChildSize: 0.48,
                    maxChildSize: 0.88,
                    // snap: true,
                    // snapSizes: const [0.38, 0.65, 0.88],
                    builder: (ctx, scrollController) {
                      return Container(
                        decoration: BoxDecoration(
                          color: notifier.containercolore,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(24)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.12),
                              blurRadius: 24,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // Drag handle + chevron hint
                            GestureDetector(
                              onTap: () {
                                // Tap cycles through snap positions
                                final next = _sheetSize < 0.5
                                    ? 0.65
                                    : _sheetSize < 0.75
                                        ? 0.88
                                        : 0.38;
                                _sheetController.animateTo(
                                  next,
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                              },
                              behavior: HitTestBehavior.opaque,
                              child: AnimatedBuilder(
                                animation: _nudgeAnim,
                                builder: (_, child) => Transform.translate(
                                  offset: Offset(0, _nudgeAnim.value),
                                  child: child,
                                ),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.only(top: 10, bottom: 4),
                                  child: Column(
                                    children: [
                                      // Animated pill — widens when dragging up
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        curve: Curves.easeOut,
                                        width: 36 +
                                            ((_sheetSize - 0.28) /
                                                        (0.88 - 0.28))
                                                    .clamp(0.0, 1.0) *
                                                20,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: notifier.isDark
                                              ? Colors.white38
                                              : Colors.grey.shade400,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                      ),
                                      // const SizedBox(height: 4),
                                      // Chevron rotates 180° when sheet is at top
                                      // AnimatedRotation(
                                      //   turns: _sheetSize > 0.75 ? 0.5 : 0.0,
                                      //   duration:
                                      //       const Duration(milliseconds: 250),
                                      //   curve: Curves.easeInOut,
                                      //   child: Icon(
                                      //     Icons.keyboard_arrow_up_rounded,
                                      //     size: 20,
                                      //     color: notifier.isDark
                                      //         ? Colors.white38
                                      //         : Colors.grey.shade400,
                                      //   ),
                                      // ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // Scrollable content
                            Expanded(
                              child: SingleChildScrollView(
                                controller: scrollController,
                                padding: EdgeInsets.fromLTRB(8, 4, 8,
                                    MediaQuery.of(ctx).padding.bottom + 8),
                                child: SafeArea(
                                  top: false,
                                  bottom: false,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // ── Section header ─────────────────
                                      // Padding(
                                      //   padding:
                                      //       const EdgeInsets.only(bottom: 14),
                                      //   child: Row(
                                      //     children: [
                                      //       Expanded(
                                      //         child: Text(
                                      //           'Choose a Ride'.tr,
                                      //           style: TextStyle(
                                      //             fontFamily:
                                      //                 AppFonts.fontFamily,
                                      //             fontSize: 20,
                                      //             fontWeight: FontWeight.w800,
                                      //             color: notifier.textColor,
                                      //             letterSpacing: -0.6,
                                      //           ),
                                      //         ),
                                      //       ),
                                      //       if (totalkm > 0)
                                      //         Container(
                                      //           padding:
                                      //               const EdgeInsets.symmetric(
                                      //                   horizontal: 10,
                                      //                   vertical: 5),
                                      //           decoration: BoxDecoration(
                                      //             color: const Color(0xFFF6C945)
                                      //                 .withOpacity(0.12),
                                      //             borderRadius:
                                      //                 BorderRadius.circular(20),
                                      //           ),
                                      //           child: Row(
                                      //             mainAxisSize:
                                      //                 MainAxisSize.min,
                                      //             children: [
                                      //               const Icon(
                                      //                   Icons
                                      //                       .navigation_rounded,
                                      //                   size: 12,
                                      //                   color:
                                      //                       Color(0xFFF6C945)),
                                      //               const SizedBox(width: 4),
                                      //               Text(
                                      //                 '${totalkm.toStringAsFixed(1)} km  ·  ${(int.tryParse(tot_hour) ?? 0) > 0 ? '$tot_hour h ' : ''}$tot_time min',
                                      //                 style: TextStyle(
                                      //                   fontFamily:
                                      //                       AppFonts.fontFamily,
                                      //                   fontSize: 12,
                                      //                   fontWeight:
                                      //                       FontWeight.w600,
                                      //                   color:
                                      //                       notifier.textColor,
                                      //                 ),
                                      //               ),
                                      //             ],
                                      //           ),
                                      //         ),
                                      //     ],
                                      //   ),
                                      // ),
                                      // if (modual_calculateController
                                      //             .couriermodualCalculateApiModel !=
                                      //         null &&
                                      //     modual_calculateController
                                      //         .couriermodualCalculateApiModel!
                                      //         .caldriver!
                                      //         .isNotEmpty)
                                      //   Padding(
                                      //     padding: const EdgeInsets.symmetric(
                                      //         horizontal: 16),
                                      //     child: InkWell(
                                      //       onTap: () {
                                      //         setState(() {
                                      //           select = -2;

                                      //           vihicalname = "Courier";
                                      //           vihicalimage =
                                      //               "assets/images/courier.png";
                                      //           parcelVehicle_id =
                                      //               modual_calculateController
                                      //                   .couriermodualCalculateApiModel!
                                      //                   .caldriver![0]
                                      //                   .id!
                                      //                   .toString();
                                      //           parcelPrice = double.tryParse(
                                      //                   modual_calculateController
                                      //                       .couriermodualCalculateApiModel!
                                      //                       .caldriver![0]
                                      //                       .finalPrice
                                      //                       .toString()) ??
                                      //               0.0;
                                      //           vihicalrice = parcelPrice;
                                      //           parcelMidseconde =
                                      //               modual_calculateController
                                      //                   .couriermodualCalculateApiModel!
                                      //                   .caldriver![0]
                                      //                   .id!;

                                      //           parcelTotalkm = double.parse(
                                      //               modual_calculateController
                                      //                   .couriermodualCalculateApiModel!
                                      //                   .caldriver![0]
                                      //                   .dropKm!
                                      //                   .toString());
                                      //           parcelTot_time =
                                      //               modual_calculateController
                                      //                   .couriermodualCalculateApiModel!
                                      //                   .caldriver![0]
                                      //                   .dropTime!
                                      //                   .toString();
                                      //           parcelTot_hour =
                                      //               modual_calculateController
                                      //                   .couriermodualCalculateApiModel!
                                      //                   .caldriver![0]
                                      //                   .dropHour!
                                      //                   .toString();
                                      //         });

                                      //         parcelCalculateApiController
                                      //             .vihicalcalculateApi(
                                      //                 uid: parcel_useridgloable
                                      //                     .toString(),
                                      //                 mid: parcelMidseconde.toString(),
                                      //                 weight: weight,
                                      //                 pickup_lat_lon:
                                      //                     "$latitudepick,$longitudepick",
                                      //                 drop_lat_lon:
                                      //                     "$latitudedrop,$longitudedrop",
                                      //                 drop_lat_lon_list: onlypass)
                                      //             .then(
                                      //           (value) {
                                      //             setState(() {});

                                      //             if (value["Result"] == true) {
                                      //               for (int i = 0;
                                      //                   i <
                                      //                       parcelCalculateApiController
                                      //                           .parcelCalculateModel!
                                      //                           .calDriver!
                                      //                           .length;
                                      //                   i++) {
                                      //                 // print("+++parcelCalculateApiController.parcelCalculateModel!.caldriver!.length+++:-- ${parcelCalculateApiController.parcelCalculateModel!.caldriver!.length}");
                                      //                 vihicallocationsbiddingoff.add(LatLng(
                                      //                     double.parse(
                                      //                         parcelCalculateApiController
                                      //                             .parcelCalculateModel!
                                      //                             .calDriver![i]
                                      //                             .latitude!),
                                      //                     double.parse(
                                      //                         parcelCalculateApiController
                                      //                             .parcelCalculateModel!
                                      //                             .calDriver![i]
                                      //                             .longitude!)));
                                      //                 _iconPathsbiddingoff.add(
                                      //                     "${parcelCalculateApiController.parcelCalculateModel!.calDriver![i].image}");
                                      //               }
                                      //               _addMarkers();
                                      //             } else {
                                      //               markers.clear();
                                      //               _addMarker(
                                      //                   LatLng(widget.latpic,
                                      //                       widget.longpic),
                                      //                   "origin",
                                      //                   BitmapDescriptor.defaultMarker);

                                      //               /// destination marker
                                      //               _addMarker2(
                                      //                   LatLng(widget.latdrop,
                                      //                       widget.longdrop),
                                      //                   "destination",
                                      //                   BitmapDescriptor
                                      //                       .defaultMarkerWithHue(90));

                                      //               for (int a = 0;
                                      //                   a < _dropOffPoints.length;
                                      //                   a++) {
                                      //                 _addMarker3("destination");
                                      //               }

                                      //               getDirections(
                                      //                   lat1: PointLatLng(widget.latpic,
                                      //                       widget.longpic),
                                      //                   lat2: PointLatLng(
                                      //                       widget.latdrop,
                                      //                       widget.longdrop),
                                      //                   dropOffPoints: _dropOffPoints);
                                      //             }
                                      //           },
                                      //         );
                                      //       },
                                      //       child: _courierBoxUI(
                                      //           select == -2,
                                      //           notifier,
                                      //           theamcolor,
                                      //           double.tryParse(modual_calculateController
                                      //                   .couriermodualCalculateApiModel!
                                      //                   .caldriver![0]
                                      //                   .finalPrice
                                      //                   .toString()) ??
                                      //               0.0,
                                      //           modual_calculateController
                                      //               .couriermodualCalculateApiModel!
                                      //               .caldriver![0]
                                      //               .dropTime!
                                      //               .toString()),
                                      //     ),
                                      //   ),
                                      // const SizedBox(
                                      //   height: 10,
                                      // ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 0),
                                        child: ListView.separated(
                                            padding: EdgeInsets.zero,
                                            separatorBuilder: (context, index) {
                                              return Divider(
                                                height: 1,
                                                thickness: 1,
                                                color: notifier.isDark
                                                    ? Colors.white
                                                        .withOpacity(0.06)
                                                    : Colors.grey.shade100,
                                              );
                                            },
                                            shrinkWrap: true,
                                            scrollDirection: Axis.vertical,
                                            physics:
                                                const NeverScrollableScrollPhysics(),
                                            itemCount:
                                                modual_calculateController
                                                    .modualCalculateApiModel!
                                                    .caldriver!
                                                    .length,
                                            itemBuilder: (BuildContext context,
                                                int index) {
                                              // --------------------------------
                                              final realIndex = index;
                                              final cardDriver =
                                                  modual_calculateController
                                                      .modualCalculateApiModel!
                                                      .caldriver![realIndex];
                                              final isAvailable =
                                                  cardDriver.isAvailable !=
                                                      false;
                                              return InkWell(
                                                onTap: () {
                                                  if (!isAvailable) return;
                                                  setState(() {
                                                    select = realIndex;
                                                    _fareBreakdownExpanded =
                                                        false;
                                                    // markers.clear();
                                                    vihicallocationsbiddingoff
                                                        .clear();
                                                    _iconPathsbiddingoff
                                                        .clear();
                                                    print(
                                                        "++++vihicallocationsbiddingoff+++++:-- $vihicallocationsbiddingoff");
                                                    print(
                                                        "+++++_iconPathsbiddingoff++++++++++:-- $_iconPathsbiddingoff");
                                                    setState(() {});

                                                    midseconde =
                                                        modual_calculateController
                                                            .modualCalculateApiModel!
                                                            .caldriver![
                                                                realIndex]
                                                            .id!;
                                                    final tappedDriver =
                                                        modual_calculateController
                                                            .modualCalculateApiModel!
                                                            .caldriver![realIndex];
                                                    final isWalletPay =
                                                        paymentname
                                                            .toLowerCase()
                                                            .contains('wallet');
                                                    final walletFareVal =
                                                        tappedDriver
                                                            .walletPromotion
                                                            ?.walletFare;
                                                    vihicalrice = (isWalletPay &&
                                                            walletFareVal !=
                                                                null &&
                                                            walletFareVal > 0)
                                                        ? walletFareVal
                                                            .toDouble()
                                                        : double.parse(
                                                            tappedDriver
                                                                .finalPrice!
                                                                .toString());
                                                    totalkm = double.parse(
                                                        modual_calculateController
                                                            .modualCalculateApiModel!
                                                            .caldriver![
                                                                realIndex]
                                                            .dropKm!
                                                            .toString());
                                                    tot_time =
                                                        modual_calculateController
                                                            .modualCalculateApiModel!
                                                            .caldriver![
                                                                realIndex]
                                                            .dropTime!
                                                            .toString();
                                                    tot_hour =
                                                        modual_calculateController
                                                            .modualCalculateApiModel!
                                                            .caldriver![
                                                                realIndex]
                                                            .dropHour!
                                                            .toString();
                                                    tot_secound = "0";

                                                    setState(() {
                                                      vihicalname =
                                                          modual_calculateController
                                                              .modualCalculateApiModel!
                                                              .caldriver![
                                                                  realIndex]
                                                              .name!
                                                              .toString();
                                                      vihicalimage =
                                                          modual_calculateController
                                                              .modualCalculateApiModel!
                                                              .caldriver![
                                                                  realIndex]
                                                              .image!
                                                              .toString();
                                                      vehicle_id =
                                                          modual_calculateController
                                                              .modualCalculateApiModel!
                                                              .caldriver![
                                                                  realIndex]
                                                              .id!
                                                              .toString();
                                                    });
                                                    print(
                                                        "+++++dropprice++++++++++:-- $vihicalrice");

                                                    vihicalCalculateController
                                                        .vihicalcalculateApi(
                                                            uid: useridgloable
                                                                .toString(),
                                                            mid: midseconde
                                                                .toString(),
                                                            pickup_lat_lon:
                                                                "$latitudepick,$longitudepick",
                                                            drop_lat_lon:
                                                                "$latitudedrop,$longitudedrop",
                                                            drop_lat_lon_list:
                                                                onlypass)
                                                        .then(
                                                      (value) {
                                                        setState(() {});

                                                        if (value["Result"] ==
                                                            true) {
                                                          // Lock in the driver list at card-tap time.
                                                          // The homemap socket will keep re-fetching
                                                          // vihical_calculate and overwriting driverId,
                                                          // so we snapshot it now for the Book call.
                                                          _bookingDriverIds = List<
                                                                  int>.from(
                                                              vihicalCalculateController
                                                                      .vihicalCalculateModel
                                                                      ?.driverId ??
                                                                  []);
                                                          print(
                                                              "++++ _bookingDriverIds snapshot ++++ : $_bookingDriverIds");

                                                          for (int i = 0;
                                                              i <
                                                                  vihicalCalculateController
                                                                      .vihicalCalculateModel!
                                                                      .caldriver!
                                                                      .length;
                                                              i++) {
                                                            // print("+++vihicalCalculateController.vihicalCalculateModel!.caldriver!.length+++:-- ${vihicalCalculateController.vihicalCalculateModel!.caldriver!.length}");
                                                            vihicallocationsbiddingoff.add(LatLng(
                                                                double.parse(vihicalCalculateController
                                                                    .vihicalCalculateModel!
                                                                    .caldriver![
                                                                        i]
                                                                    .latitude!),
                                                                double.parse(vihicalCalculateController
                                                                    .vihicalCalculateModel!
                                                                    .caldriver![
                                                                        i]
                                                                    .longitude!)));
                                                            _iconPathsbiddingoff
                                                                .add(
                                                                    "${vihicalCalculateController.vihicalCalculateModel!.caldriver![i].image}");
                                                          }
                                                          _addMarkers();
                                                        } else {
                                                          markers.clear();
                                                          _addMarker(
                                                              LatLng(
                                                                  widget.latpic,
                                                                  widget
                                                                      .longpic),
                                                              "origin",
                                                              BitmapDescriptor
                                                                  .defaultMarker);

                                                          /// destination marker
                                                          _addMarker2(
                                                              LatLng(
                                                                  widget
                                                                      .latdrop,
                                                                  widget
                                                                      .longdrop),
                                                              "destination",
                                                              BitmapDescriptor
                                                                  .defaultMarkerWithHue(
                                                                      90));

                                                          for (int a = 0;
                                                              a <
                                                                  _dropOffPoints
                                                                      .length;
                                                              a++) {
                                                            _addMarker3(
                                                                "destination");
                                                          }

                                                          getDirections(
                                                              lat1: PointLatLng(
                                                                  widget.latpic,
                                                                  widget
                                                                      .longpic),
                                                              lat2: PointLatLng(
                                                                  widget
                                                                      .latdrop,
                                                                  widget
                                                                      .longdrop),
                                                              dropOffPoints:
                                                                  _dropOffPoints);
                                                        }
                                                      },
                                                    );
                                                    // print("+++midseconde+++:-- ${midseconde}");
                                                  });
                                                },
                                                child: Opacity(
                                                  opacity:
                                                      isAvailable ? 1.0 : 0.45,
                                                  child: AnimatedContainer(
                                                    duration: const Duration(
                                                        milliseconds: 180),
                                                    curve: Curves.easeOut,
                                                    width: Get.width,
                                                    margin: EdgeInsets
                                                        .symmetric(
                                                        horizontal: select ==
                                                                realIndex
                                                            ? 8
                                                            : 0,
                                                        vertical: select ==
                                                                realIndex
                                                            ? 4
                                                            : 0),
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 10,
                                                        vertical: 14),
                                                    decoration: BoxDecoration(
                                                      color: select == realIndex
                                                          ? (notifier.isDark
                                                              ? const Color(
                                                                      0xFFF6C945)
                                                                  .withOpacity(
                                                                      0.14)
                                                              : const Color(
                                                                  0xFFFFF4C7))
                                                          : Colors.transparent,
                                                      borderRadius: BorderRadius
                                                          .circular(
                                                              select == realIndex
                                                                  ? 14
                                                                  : 0),
                                                      border: select ==
                                                              realIndex
                                                          ? Border.all(
                                                              color: const Color(
                                                                  0xFFF6C945),
                                                              width: 2,
                                                            )
                                                          : null,
                                                      boxShadow: select ==
                                                              realIndex
                                                          ? [
                                                              BoxShadow(
                                                                color: const Color(
                                                                        0xFFF6C945)
                                                                    .withOpacity(
                                                                        0.22),
                                                                blurRadius: 10,
                                                                offset: const Offset(
                                                                    0, 3),
                                                              )
                                                            ]
                                                          : null,
                                                    ),
                                                    child: Row(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .center,
                                                      children: [
                                                        // Vehicle image
                                                        SizedBox(
                                                          width: 86,
                                                          height: 54,
                                                          child:
                                                              CachedNetworkImage(
                                                            imageUrl: cardDriver
                                                                    .image ??
                                                                '',
                                                            fit: BoxFit.contain,
                                                            errorWidget:
                                                                (context, url,
                                                                        error) =>
                                                                    Image.asset(
                                                              'assets/images/Motorcycle.png',
                                                              fit: BoxFit
                                                                  .contain,
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 12),
                                                        // Vehicle details + price
                                                        Expanded(
                                                          child: Builder(
                                                              builder:
                                                                  (context) {
                                                            final driver =
                                                                modual_calculateController
                                                                        .modualCalculateApiModel!
                                                                        .caldriver![
                                                                    realIndex];
                                                            final isWalletSelected =
                                                                paymentname
                                                                    .toLowerCase()
                                                                    .contains(
                                                                        'wallet');
                                                            final promo = driver
                                                                .walletPromotion;
                                                            final showWalletFare =
                                                                isWalletSelected &&
                                                                    promo !=
                                                                        null &&
                                                                    (promo.walletFare ??
                                                                            0) >
                                                                        0;
                                                            final regularPrice = driver
                                                                    .finalPrice ??
                                                                driver
                                                                    .fareBreakdown
                                                                    ?.customerPays;
                                                            final capacity =
                                                                driver.passengerCapacity ??
                                                                    0;
                                                            final eta = driver
                                                                    .driPicTime ??
                                                                '—';

                                                            // Build drop time string e.g. "Drop 12:24 pm"
                                                            final now =
                                                                DateTime.now();
                                                            final dropMins = (driver
                                                                            .dropTime ??
                                                                        0)
                                                                    .toInt() +
                                                                (driver.dropHour ??
                                                                            0)
                                                                        .toInt() *
                                                                    60 +
                                                                (driver.driPicTime !=
                                                                        null
                                                                    ? int.tryParse(
                                                                            driver.driPicTime!) ??
                                                                        0
                                                                    : 0);
                                                            final dropTime = now
                                                                .add(Duration(
                                                                    minutes:
                                                                        dropMins));
                                                            final dropStr =
                                                                'Drop ${dropTime.hour > 12 ? dropTime.hour - 12 : dropTime.hour == 0 ? 12 : dropTime.hour}:${dropTime.minute.toString().padLeft(2, '0')} ${dropTime.hour >= 12 ? 'pm' : 'am'}';

                                                            return Row(
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .center,
                                                              children: [
                                                                // Left: name + subtitle
                                                                Expanded(
                                                                  child: Column(
                                                                    crossAxisAlignment:
                                                                        CrossAxisAlignment
                                                                            .start,
                                                                    mainAxisSize:
                                                                        MainAxisSize
                                                                            .min,
                                                                    children: [
                                                                      // Name + capacity + (optional) Quickest pill in a Wrap
                                                                      // so the badge naturally drops to the next line when
                                                                      // the vehicle name is wide / the device has large
                                                                      // accessibility text. Keeps name at full size — no
                                                                      // FittedBox shrinking like before.
                                                                      Wrap(
                                                                        spacing: 6,
                                                                        runSpacing: 4,
                                                                        crossAxisAlignment: WrapCrossAlignment.center,
                                                                        children: [
                                                                          Text(
                                                                            cardDriver.name ?? '',
                                                                            style: TextStyle(
                                                                              color: notifier.textColor,
                                                                              fontSize: 17,
                                                                              fontFamily: AppFonts.fontFamily,
                                                                              fontWeight: FontWeight.w700,
                                                                              letterSpacing: -0.3,
                                                                            ),
                                                                          ),
                                                                          // Capacity badge
                                                                          Row(
                                                                            mainAxisSize:
                                                                                MainAxisSize.min,
                                                                            children: [
                                                                              Icon(Icons.person, size: 13, color: Colors.grey.shade500),
                                                                              const SizedBox(width: 2),
                                                                              Text(
                                                                                '$capacity',
                                                                                style: TextStyle(
                                                                                  fontSize: 13,
                                                                                  color: Colors.grey.shade500,
                                                                                  fontFamily: AppFonts.fontFamily,
                                                                                  fontWeight: FontWeight.w500,
                                                                                ),
                                                                              ),
                                                                            ],
                                                                          ),
                                                                          // Quickest pill — just "⚡ Quickest" now (Rapido-style).
                                                                          // Previously included the admin's priorityLabel
                                                                          // ("Priority ⚡ Quickest") which made the badge
                                                                          // long enough to force the whole row to shrink.
                                                                          if (cardDriver.isPriority == true)
                                                                            Container(
                                                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                                              decoration: BoxDecoration(
                                                                                color: const Color(0xFFEDE7FF),
                                                                                borderRadius: BorderRadius.circular(20),
                                                                              ),
                                                                              child: Text(
                                                                                '⚡ ' + 'Quickest'.tr,
                                                                                style: const TextStyle(
                                                                                  color: Color(0xFF5B3FB0),
                                                                                  fontSize: 10,
                                                                                  fontFamily: AppFonts.fontFamily,
                                                                                  fontWeight: FontWeight.w700,
                                                                                ),
                                                                              ),
                                                                            ),
                                                                          // Hardcoded Fastest/Popular badge — disabled
                                                                          // per request. Bring it back by uncommenting
                                                                          // this block if the static tag is wanted again.
                                                                          // else if (_getVehicleTag(cardDriver.name) !=
                                                                          //     null) ...[
                                                                          //   const SizedBox(width: 6),
                                                                          //   Container(
                                                                          //     padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                                          //     decoration: BoxDecoration(
                                                                          //       color: const Color(0xFFF6C945),
                                                                          //       borderRadius: BorderRadius.circular(20),
                                                                          //     ),
                                                                          //     child: Text(
                                                                          //       _getVehicleTag(cardDriver.name)!,
                                                                          //       style: const TextStyle(
                                                                          //         color: Colors.black87,
                                                                          //         fontSize: 10,
                                                                          //         fontFamily: AppFonts.fontFamily,
                                                                          //         fontWeight: FontWeight.w700,
                                                                          //       ),
                                                                          //     ),
                                                                          //   ),
                                                                          // ],
                                                                        ],
                                                                      ),
                                                                      const SizedBox(
                                                                          height:
                                                                              3),
                                                                      // Subtitle: description if any
                                                                      if (cardDriver.description !=
                                                                              null &&
                                                                          cardDriver
                                                                              .description!
                                                                              .isNotEmpty)
                                                                        Text(
                                                                          cardDriver
                                                                              .description!,
                                                                          style:
                                                                              TextStyle(
                                                                            color:
                                                                                Colors.grey.shade500,
                                                                            fontSize:
                                                                                12,
                                                                            fontFamily:
                                                                                AppFonts.fontFamily,
                                                                            fontWeight:
                                                                                FontWeight.w400,
                                                                          ),
                                                                          maxLines:
                                                                              1,
                                                                          overflow:
                                                                              TextOverflow.ellipsis,
                                                                        ),
                                                                      const SizedBox(
                                                                          height:
                                                                              2),
                                                                      // ETA + drop time
                                                                      Text(
                                                                        '$eta mins away  ·  $dropStr',
                                                                        style:
                                                                            TextStyle(
                                                                          color: Colors
                                                                              .grey
                                                                              .shade500,
                                                                          fontSize:
                                                                              12,
                                                                          fontFamily:
                                                                              AppFonts.fontFamily,
                                                                          fontWeight:
                                                                              FontWeight.w500,
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ),
                                                                const SizedBox(
                                                                    width: 10),
                                                                // Right: price
                                                                Column(
                                                                  crossAxisAlignment:
                                                                      CrossAxisAlignment
                                                                          .end,
                                                                  mainAxisSize:
                                                                      MainAxisSize
                                                                          .min,
                                                                  children: [
                                                                    Text(
                                                                      showWalletFare
                                                                          ? "$currencyy${promo.walletFare}"
                                                                          : "$currencyy$regularPrice",
                                                                      style:
                                                                          TextStyle(
                                                                        color: notifier
                                                                            .textColor,
                                                                        fontSize:
                                                                            20,
                                                                        fontFamily:
                                                                            AppFonts.fontFamily,
                                                                        fontWeight:
                                                                            FontWeight.w700,
                                                                        letterSpacing:
                                                                            -0.5,
                                                                        height:
                                                                            1,
                                                                      ),
                                                                    ),
                                                                    if (showWalletFare) ...[
                                                                      const SizedBox(height: 2),
                                                                      Text(
                                                                        "$currencyy$regularPrice",
                                                                        style: const TextStyle(
                                                                          fontSize: 12,
                                                                          fontFamily: AppFonts.fontFamily,
                                                                          color: Colors.grey,
                                                                          decoration: TextDecoration.lineThrough,
                                                                          height: 1,
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ],
                                                                ),
                                                              ],
                                                            );
                                                          }),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }),
                                      ),
                                      const SizedBox(height: 8),

                                      // Fare breakdown for selected vehicle
                                      if (select >= 0 &&
                                          select <
                                              (modual_calculateController
                                                      .modualCalculateApiModel
                                                      ?.caldriver
                                                      ?.length ??
                                                  0))
                                        Builder(builder: (context) {
                                          final driver =
                                              modual_calculateController
                                                  .modualCalculateApiModel!
                                                  .caldriver![select];
                                          final fb = driver.fareBreakdown;
                                          return Container(
                                            margin: const EdgeInsets.only(
                                                bottom: 8),
                                            decoration: BoxDecoration(
                                              color: notifier.containercolore,
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                color: notifier.isDark
                                                    ? Colors.white
                                                        .withOpacity(0.06)
                                                    : Colors.grey.shade200,
                                              ),
                                            ),
                                            child: Column(
                                              children: [
                                                // Header row — always visible
                                                InkWell(
                                                  onTap: () => setState(() =>
                                                      _fareBreakdownExpanded =
                                                          !_fareBreakdownExpanded),
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                  child: Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 16,
                                                        vertical: 12),
                                                    child: Row(
                                                      children: [
                                                        Text(
                                                          'Fare Breakdown',
                                                          style: TextStyle(
                                                            fontFamily: AppFonts
                                                                .fontFamily,
                                                            fontSize: 14,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: notifier
                                                                .textColor,
                                                          ),
                                                        ),
                                                        const Spacer(),
                                                        Icon(
                                                          _fareBreakdownExpanded
                                                              ? Icons
                                                                  .keyboard_arrow_up
                                                              : Icons
                                                                  .keyboard_arrow_down,
                                                          color: Colors.grey,
                                                          size: 20,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                // Expandable rows
                                                if (_fareBreakdownExpanded &&
                                                    fb != null) ...[
                                                  Divider(
                                                      height: 1,
                                                      color: notifier.isDark
                                                          ? Colors.white12
                                                          : Colors
                                                              .grey.shade100),
                                                  Padding(
                                                    padding: const EdgeInsets
                                                        .fromLTRB(
                                                        16, 10, 16, 14),
                                                    child: Column(
                                                      children: [
                                                        _breakdownRow(
                                                            'Base Fare',
                                                            '$currencyy${(fb.baseFare ?? 0).toStringAsFixed(2)}',
                                                            notifier),
                                                        if ((fb.platformFee ??
                                                                0) >
                                                            0)
                                                          _breakdownRow(
                                                              'Platform Fee',
                                                              '$currencyy${(fb.platformFee ?? 0).toStringAsFixed(2)}',
                                                              notifier),
                                                        if ((modual_calculateController
                                                                    .modualCalculateApiModel
                                                                    ?.cancellationPenalty ??
                                                                0) >
                                                            0)
                                                          _breakdownRow(
                                                              'Previous Cancellation',
                                                              '$currencyy${(modual_calculateController.modualCalculateApiModel?.cancellationPenalty ?? 0).toStringAsFixed(2)}',
                                                              notifier),
                                                        if ((fb.rideGst ?? 0) >
                                                            0)
                                                          _breakdownRow(
                                                              'GST on Ride',
                                                              '$currencyy${(fb.rideGst ?? 0).toStringAsFixed(2)}',
                                                              notifier),
                                                        if ((fb.userPlatformGst ??
                                                                0) >
                                                            0)
                                                          _breakdownRow(
                                                              'GST on Platform Fee',
                                                              '$currencyy${(fb.userPlatformGst ?? 0).toStringAsFixed(2)}',
                                                              notifier),
                                                        const SizedBox(
                                                            height: 6),
                                                        Divider(
                                                            height: 1,
                                                            color: notifier
                                                                    .isDark
                                                                ? Colors.white12
                                                                : Colors.grey
                                                                    .shade200),
                                                        const SizedBox(
                                                            height: 6),
                                                        _breakdownRow(
                                                            'Total',
                                                            '$currencyy${(fb.customerPays ?? driver.finalPrice ?? 0).toStringAsFixed(2)}',
                                                            notifier,
                                                            isBold: true),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          );
                                        }),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: notifier.containercolore,
                                border: Border(
                                  top: BorderSide(
                                    color: notifier.isDark
                                        ? Colors.white.withOpacity(0.07)
                                        : Colors.grey.shade200,
                                  ),
                                ),
                              ),
                              child: SafeArea(
                                top: false,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // ── Cash | Offers row ─────────────────
                                    IntrinsicHeight(
                                      child: Row(
                                        children: [
                                          // ── Payment / Cash ────────────────
                                          Expanded(
                                            flex: 2,
                                            child: GestureDetector(
                                              onTap: () async {
                                                final result =
                                                    await showModalBottomSheet(
                                                  shape:
                                                      const RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.only(
                                                            topLeft: Radius
                                                                .circular(15),
                                                            topRight:
                                                                Radius.circular(
                                                                    15)),
                                                  ),
                                                  context: context,
                                                  builder:
                                                      (BuildContext context) {
                                                    bool walletFetched = false;
                                                    double sheetWalletAmount =
                                                        walleteamount
                                                            .toDouble();
                                                    return StatefulBuilder(
                                                        builder: (context,
                                                            setState) {
                                                      // Fetch wallet balance once when sheet opens, using sheet's own setState
                                                      if (!walletFetched) {
                                                        walletFetched = true;
                                                        homeWalletApiController
                                                            .homwwalleteApi(
                                                                uid: useridgloable
                                                                    .toString(),
                                                                context:
                                                                    context)
                                                            .then((value) {
                                                          if (value == null)
                                                            return;
                                                          final rawW = value[
                                                              "wallet_amount"];
                                                          final fetched = rawW
                                                                  is num
                                                              ? rawW.toDouble()
                                                              : double.tryParse(
                                                                      rawW?.toString() ??
                                                                          '0') ??
                                                                  0.0;
                                                          walleteamount =
                                                              fetched;
                                                          setState(() {
                                                            sheetWalletAmount =
                                                                fetched;
                                                          });
                                                        });
                                                      }
                                                      if (payment == null ||
                                                          payment == 0) {
                                                        final cash = paymentGetApiController
                                                            .paymentgetwayapi!
                                                            .paymentList!
                                                            .firstWhere((item) =>
                                                                item.name!
                                                                    .toLowerCase() ==
                                                                'cash');
                                                        setState(() {
                                                          payment = cash.id!;
                                                          paymentname =
                                                              cash.name!;
                                                          paymentType =
                                                              paymentname;
                                                        });
                                                      }
                                                      return Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal:
                                                                    24.0,
                                                                vertical: 16.0),
                                                        child: Column(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .stretch,
                                                          children: [
                                                            // Drag handle
                                                            Center(
                                                              child: Container(
                                                                width: 36,
                                                                height: 4,
                                                                margin:
                                                                    const EdgeInsets
                                                                        .only(
                                                                        bottom:
                                                                            20.0),
                                                                decoration:
                                                                    BoxDecoration(
                                                                  color: Colors
                                                                      .black
                                                                      .withOpacity(
                                                                          0.15),
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              4),
                                                                ),
                                                              ),
                                                            ),
                                                            Text(
                                                              'Payment Method'
                                                                  .tr,
                                                              style: TextStyle(
                                                                fontFamily: AppFonts
                                                                    .fontFamily,
                                                                fontSize: 20.0,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w800,
                                                                color: Colors
                                                                    .black,
                                                                letterSpacing:
                                                                    -0.4,
                                                                height: 1.2,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                                height: 20.0),
                                                            ...paymentGetApiController
                                                                .paymentgetwayapi!
                                                                .paymentList!
                                                                .where((p) {
                                                                  final n = p
                                                                          .name
                                                                          ?.toLowerCase() ??
                                                                      '';
                                                                  return n.contains(
                                                                          "cash") ||
                                                                      n.contains(
                                                                          "wallet");
                                                                })
                                                                .toList()
                                                                .asMap()
                                                                .entries
                                                                .map((entry) {
                                                                  final index =
                                                                      entry.key;
                                                                  final paymentItem =
                                                                      entry
                                                                          .value;
                                                                  final nameL =
                                                                      paymentItem
                                                                              .name
                                                                              ?.toLowerCase() ??
                                                                          '';
                                                                  final isCash =
                                                                      nameL.contains(
                                                                          "cash");
                                                                  final isWallet =
                                                                      nameL.contains(
                                                                          "wallet");
                                                                  // Selected vehicle fare for wallet eligibility check
                                                                  final rideFare = (select >=
                                                                              0 &&
                                                                          select <
                                                                              (modual_calculateController.modualCalculateApiModel?.caldriver?.length ??
                                                                                  0))
                                                                      ? ((modual_calculateController.modualCalculateApiModel!.caldriver![select].customerTotal ??
                                                                              modual_calculateController.modualCalculateApiModel!.caldriver![select].finalPrice ??
                                                                              0))
                                                                          .toDouble()
                                                                      : 0.0;
                                                                  // If rideFare couldn't be determined, enable wallet whenever balance > 0
                                                                  final walletEligible = isWallet &&
                                                                      sheetWalletAmount >
                                                                          0 &&
                                                                      (rideFare ==
                                                                              0 ||
                                                                          sheetWalletAmount >=
                                                                              rideFare);
                                                                  final isSelectable =
                                                                      isCash ||
                                                                          walletEligible;
                                                                  final isSelected =
                                                                      payment ==
                                                                          paymentItem
                                                                              .id!;
                                                                  // Always show wallet regardless of status; hide other disabled items
                                                                  return (paymentItem.status ==
                                                                              "0" &&
                                                                          !isWallet)
                                                                      ? const SizedBox()
                                                                      : Padding(
                                                                          padding: const EdgeInsets
                                                                              .only(
                                                                              bottom: 10.0),
                                                                          child:
                                                                              GestureDetector(
                                                                            onTap: isSelectable
                                                                                ? () {
                                                                                    setState(() {
                                                                                      payment = paymentItem.id!;
                                                                                      paymentname = paymentItem.name!;
                                                                                      paymentType = paymentname;
                                                                                      selectedOption = paymentItem.id.toString();
                                                                                      selectBoring = paymentItem.image.toString();
                                                                                    });
                                                                                  }
                                                                                : null,
                                                                            child:
                                                                                AnimatedContainer(
                                                                              duration: const Duration(milliseconds: 150),
                                                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                                                              decoration: BoxDecoration(
                                                                                color: !isSelectable
                                                                                    ? Colors.grey.shade100
                                                                                    : isSelected
                                                                                        ? const Color(0xFFF6C945).withOpacity(0.08)
                                                                                        : Colors.grey.shade50,
                                                                                borderRadius: BorderRadius.circular(14),
                                                                                border: Border.all(
                                                                                  color: isSelected && isSelectable ? const Color(0xFFF6C945) : Colors.grey.shade200,
                                                                                  width: isSelected && isSelectable ? 2 : 1,
                                                                                ),
                                                                              ),
                                                                              child: Row(
                                                                                children: [
                                                                                  Container(
                                                                                    height: 36,
                                                                                    width: 36,
                                                                                    decoration: BoxDecoration(
                                                                                      borderRadius: BorderRadius.circular(10),
                                                                                      border: Border.all(color: Colors.grey.shade200),
                                                                                      image: DecorationImage(
                                                                                        image: NetworkImage('${paymentItem.image}'),
                                                                                        fit: BoxFit.contain,
                                                                                        opacity: isSelectable ? 1.0 : 0.4,
                                                                                      ),
                                                                                    ),
                                                                                  ),
                                                                                  const SizedBox(width: 14.0),
                                                                                  Expanded(
                                                                                    child: Column(
                                                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                                                      children: [
                                                                                        Text(
                                                                                          paymentItem.name.toString(),
                                                                                          style: TextStyle(
                                                                                            fontFamily: AppFonts.fontFamily,
                                                                                            fontSize: 15.0,
                                                                                            fontWeight: FontWeight.w700,
                                                                                            color: isSelectable ? Colors.black : Colors.grey.shade400,
                                                                                            letterSpacing: -0.3,
                                                                                          ),
                                                                                        ),
                                                                                        Text(
                                                                                          isWallet
                                                                                              ? '$currencyy${sheetWalletAmount.toStringAsFixed(2)} available'
                                                                                              : isSelectable
                                                                                                  ? (paymentItem.subTitle.toString().isNotEmpty ? paymentItem.subTitle.toString() : '')
                                                                                                  : 'Coming Soon'.tr,
                                                                                          style: TextStyle(
                                                                                            fontFamily: AppFonts.fontFamily,
                                                                                            fontSize: 12.0,
                                                                                            fontWeight: FontWeight.w500,
                                                                                            color: isWallet && !walletEligible ? Colors.red.shade400 : Colors.grey.shade500,
                                                                                            fontStyle: isSelectable ? FontStyle.normal : FontStyle.italic,
                                                                                          ),
                                                                                        ),
                                                                                      ],
                                                                                    ),
                                                                                  ),
                                                                                  if (!isSelectable && !isWallet)
                                                                                    Container(
                                                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                                                      decoration: BoxDecoration(
                                                                                        color: Colors.grey.shade200,
                                                                                        borderRadius: BorderRadius.circular(8),
                                                                                      ),
                                                                                      child: Text(
                                                                                        "Soon",
                                                                                        style: TextStyle(
                                                                                          fontFamily: AppFonts.fontFamily,
                                                                                          fontSize: 10,
                                                                                          fontWeight: FontWeight.w600,
                                                                                          color: Colors.grey.shade500,
                                                                                        ),
                                                                                      ),
                                                                                    )
                                                                                  else if (isSelected)
                                                                                    Container(
                                                                                      width: 22,
                                                                                      height: 22,
                                                                                      decoration: const BoxDecoration(
                                                                                        color: Color(0xFFF6C945),
                                                                                        shape: BoxShape.circle,
                                                                                      ),
                                                                                      child: const Icon(
                                                                                        Icons.check,
                                                                                        color: Colors.black,
                                                                                        size: 14,
                                                                                      ),
                                                                                    )
                                                                                  else
                                                                                    Container(
                                                                                      width: 22,
                                                                                      height: 22,
                                                                                      decoration: BoxDecoration(
                                                                                        border: Border.all(color: Colors.grey.shade300, width: 2),
                                                                                        shape: BoxShape.circle,
                                                                                      ),
                                                                                    ),
                                                                                ],
                                                                              ),
                                                                            ),
                                                                          ),
                                                                        );
                                                                })
                                                                .toList(),
                                                            const SizedBox(
                                                                height: 16.0),
                                                            SizedBox(
                                                              width: double
                                                                  .infinity,
                                                              height: 54,
                                                              child:
                                                                  ElevatedButton(
                                                                onPressed: () {
                                                                  Navigator.pop(
                                                                      context,
                                                                      paymentname);
                                                                },
                                                                style: ElevatedButton
                                                                    .styleFrom(
                                                                  elevation: 0,
                                                                  backgroundColor:
                                                                      const Color(
                                                                          0xFFF6C945),
                                                                  shape:
                                                                      RoundedRectangleBorder(
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                            14),
                                                                  ),
                                                                ),
                                                                child: Text(
                                                                  'Confirm'.tr,
                                                                  style:
                                                                      TextStyle(
                                                                    fontFamily:
                                                                        AppFonts
                                                                            .fontFamily,
                                                                    fontSize:
                                                                        16,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w700,
                                                                    color: Colors
                                                                        .black,
                                                                    letterSpacing:
                                                                        -0.3,
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                                height: 20.0),
                                                          ],
                                                        ),
                                                      );
                                                    });
                                                  },
                                                );
                                                if (result != null) {
                                                  setState(() {
                                                    paymentname = result;
                                                  });
                                                }
                                              },
                                              child: Container(
                                                height: 52,
                                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                                alignment: Alignment.center,
                                                child: Row(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      paymentname.toLowerCase().contains('wallet')
                                                          ? Icons.account_balance_wallet_outlined
                                                          : Icons.money_rounded,
                                                      size: 17,
                                                      color: notifier.isDark ? Colors.white70 : Colors.grey.shade800,
                                                    ),
                                                    const SizedBox(width: 7),
                                                    Flexible(
                                                      child: Text(
                                                        paymentname.isNotEmpty ? paymentname : 'Cash'.tr,
                                                        style: TextStyle(
                                                          fontFamily: AppFonts.fontFamily,
                                                          fontSize: 14,
                                                          fontWeight: FontWeight.w600,
                                                          color: notifier.isDark ? Colors.white : Colors.grey.shade800,
                                                          letterSpacing: -0.2,
                                                        ),
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Icon(Icons.chevron_right_rounded, size: 16, color: Colors.grey.shade500),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ), // closes Expanded(flex:2)
                                          // ── Offers button (flex 1) ────
                                          Expanded(
                                            flex: 1,
                                            child: Builder(builder: (context) {
                                                // Show promo only for the selected vehicle
                                              final drivers = modual_calculateController.modualCalculateApiModel?.caldriver ?? [];
                                              String? bestLabel;
                                              if (select >= 0 && select < drivers.length) {
                                                final lbl = drivers[select].walletPromotion?.label;
                                                if (lbl != null && lbl.isNotEmpty) bestLabel = lbl;
                                              }
                                              final hasPromo = couponname.isNotEmpty || bestLabel != null;
                                              final displayLabel = couponname.isNotEmpty ? couponname : bestLabel;
                                              return GestureDetector(
                                                onTap: () => _openOffersSheet(),
                                                child: Container(
                                                  height: 52,
                                                  alignment: Alignment.center,
                                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                                  child: Column(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      Row(
                                                        mainAxisAlignment: MainAxisAlignment.center,
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Icon(
                                                            Icons.local_offer_rounded,
                                                            size: 15,
                                                            color: hasPromo
                                                                ? const Color(0xFF16A34A)
                                                                : (notifier.isDark ? Colors.white70 : Colors.grey.shade700),
                                                          ),
                                                          const SizedBox(width: 5),
                                                          Text(
                                                            'Offers',
                                                            style: TextStyle(
                                                              fontFamily: AppFonts.fontFamily,
                                                              fontSize: 14,
                                                              fontWeight: FontWeight.w600,
                                                              color: hasPromo
                                                                  ? const Color(0xFF16A34A)
                                                                  : (notifier.isDark ? Colors.white70 : Colors.grey.shade800),
                                                            ),
                                                          ),
                                                          const SizedBox(width: 3),
                                                          Icon(Icons.chevron_right_rounded, size: 15, color: Colors.grey.shade500),
                                                        ],
                                                      ),
                                                      if (displayLabel != null) ...[
                                                        const SizedBox(height: 2),
                                                        Text(
                                                          displayLabel,
                                                          style: const TextStyle(
                                                            fontSize: 10,
                                                            fontWeight: FontWeight.w700,
                                                            color: Color(0xFF16A34A),
                                                          ),
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                              );
                                            }),
                                          ),
                                        ], // closes IntrinsicHeight Row children
                                      ), // closes IntrinsicHeight Row
                                    ), // closes IntrinsicHeight
                                    // ── Full-width divider ───────────────
                                    Divider(
                                      height: 1,
                                      thickness: 1,
                                      color: notifier.isDark
                                          ? Colors.white.withOpacity(0.07)
                                          : Colors.grey.shade200,
                                    ),
                                    // ── Full-width Book button ────────────
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          8, 10, 12, 10),
                                      child: modual_calculateController
                                                  .isLoading ||
                                              vihicalCalculateController
                                                  .isLoading
                                          ? SizedBox(
                                              width: double.infinity,
                                              height: 54,
                                              child: ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  elevation: 0,
                                                  backgroundColor:
                                                      const Color(0xFFF6C945),
                                                  shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              30)),
                                                ),
                                                onPressed: null,
                                                child: const PleaseWaitWidget(
                                                    textColor: Colors.black87),
                                              ),
                                            )
                                          : select == -1
                                              ? SizedBox(
                                                  width: double.infinity,
                                                  height: 54,
                                                  child: ElevatedButton(
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      elevation: 0,
                                                      backgroundColor:
                                                          const Color(
                                                                  0xFFF6C945)
                                                              .withOpacity(
                                                                  0.45),
                                                      shape:
                                                          RoundedRectangleBorder(
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          30)),
                                                    ),
                                                    onPressed: null,
                                                    child: Text(
                                                      'Select Vehicle'.tr,
                                                      style: TextStyle(
                                                        fontFamily:
                                                            AppFonts.fontFamily,
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Colors.black54,
                                                        letterSpacing: -0.3,
                                                      ),
                                                    ),
                                                  ),
                                                )
                                              : SizedBox(
                                                  width: double.infinity,
                                                  height: 54,
                                                  child: ElevatedButton(
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      elevation: 0,
                                                      backgroundColor:
                                                          const Color(
                                                              0xFFF6C945),
                                                      shape:
                                                          RoundedRectangleBorder(
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          30)),
                                                    ),
                                                    onPressed: () {
                                                      {
                                                        tipController
                                                            .selectedTip
                                                            .value = 0;
                                                        tipPrice = 0.0;
                                                        homeWalletApiController
                                                            .homwwalleteApi(
                                                                uid: useridgloable
                                                                    .toString(),
                                                                context:
                                                                    context)
                                                            .then((value) {
                                                          if (!mounted) return;
                                                          if (value == null)
                                                            return;
                                                          final rawWallet = value[
                                                              "wallet_amount"];
                                                          walleteamount = rawWallet
                                                                  is num
                                                              ? rawWallet
                                                                  .toDouble()
                                                              : double.tryParse(
                                                                      rawWallet
                                                                              ?.toString() ??
                                                                          '0') ??
                                                                  0.0;
                                                          if (mounted)
                                                            setState(() {});
                                                        });
                                                        percentValue =
                                                            List.generate(
                                                                4, (_) => 0.0,
                                                                growable: true);
                                                        if (mounted)
                                                          setState(() {
                                                            currentStoryIndex =
                                                                0;
                                                            loadertimer = false;
                                                          });
                                                        addVihicalCalculateController
                                                            .addvihicalcalculateApi(
                                                          bidd_auto_status:
                                                              "false",
                                                          pickupadd: {
                                                            "title": picktitle
                                                                    .isNotEmpty
                                                                ? picktitle
                                                                : (addresspickup?.toString().isNotEmpty ==
                                                                        true
                                                                    ? addresspickup
                                                                        .toString()
                                                                    : pickupcontroller
                                                                        .text),
                                                            "subt": picksubtitle
                                                          },
                                                          dropadd: {
                                                            "title": droptitle,
                                                            "subt": dropsubtitle
                                                          },
                                                          droplistadd:
                                                              droptitlelist,
                                                          context: context,
                                                          uid: useridgloable
                                                              .toString(),
                                                          tot_km: "$totalkm",
                                                          vehicle_id:
                                                              vehicle_id,
                                                          tot_minute: tot_time,
                                                          tot_hour: tot_hour,
                                                          m_role: mroal,
                                                          coupon_id: couponId,
                                                          payment_id:
                                                              "$payment",
                                                          driverid: _bookingDriverIds
                                                                  .isNotEmpty
                                                              ? _bookingDriverIds
                                                              : (vihicalCalculateController
                                                                      .vihicalCalculateModel
                                                                      ?.driverId ??
                                                                  []),
                                                          price: "$vihicalrice",
                                                          pickup:
                                                              "$latitudepick,$longitudepick",
                                                          drop:
                                                              "$latitudedrop,$longitudedrop",
                                                          droplist: onlypass,
                                                        )
                                                            .then((value) {
                                                          if (!mounted) return;
                                                          if (value == null ||
                                                              value["id"] ==
                                                                  null) {
                                                            if (Get.isBottomSheetOpen ==
                                                                true)
                                                              Get.back();
                                                            // When `value` is a non-null Map, the API controller has already
                                                            // shown the server message toast — don't duplicate it here.
                                                            if (value == null) {
                                                              showAppToast(
                                                                  "Something went wrong. Please try again."
                                                                      .tr);
                                                            }
                                                            return;
                                                          }
                                                          setState(() {});
                                                          request_id =
                                                              value["id"]
                                                                  .toString();
                                                          saveSearchStart(
                                                              requestId:
                                                                  request_id);
                                                          socateempt();
                                                        });
                                                        clearSearchStart();
                                                        commonbottomsheetrequestsend(
                                                            context: context,
                                                            uid: useridgloable
                                                                .toString());
                                                      }
                                                    },
                                                    child: Text(
                                                      "Book ${vihicalname.isEmpty ? 'Ride' : vihicalname} · $currencyy${vihicalrice.toStringAsFixed(0)}",
                                                      style: const TextStyle(
                                                        fontFamily:
                                                            AppFonts.fontFamily,
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Colors.black87,
                                                        letterSpacing: -0.3,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                    ), // closes Padding (book button)
                                  ], // closes Column children
                                ), // closes Column
                              ), // closes SafeArea
                            ), // closes Container (bottom bar)
                          ],
                        ),
                      ); // closes Container / builder return
                    },
                  ), // closes DraggableScrollableSheet
                ), // closes AnimatedBuilder
              ],
            );
          },
        ),
      ),
    );
  }

  /// Show the active-coupons bottom sheet. Loads payment metadata (which
  /// carries `coupon_list` from the admin panel) on demand if it hasn't
  /// been fetched yet, then renders each coupon with an Apply / Remove
  /// affordance. Applying writes [couponId] / [couponname] which the
  /// addVihical booking call already forwards as `coupon_id`.
  Future<void> _openOffersSheet() async {
    // Lazy-load: paymentgetwayapi is populated on the customer's first
    // map/home visit, but if this screen was pushed directly (deep link,
    // book-again) we may not have it yet.
    if (paymentGetApiController.paymentgetwayapi?.couponList == null) {
      await paymentGetApiController.paymentlistApi(context);
      if (!mounted) return;
    }
    final coupons =
        paymentGetApiController.paymentgetwayapi?.couponList ?? const [];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(builder: (sheetCtx, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              16 + MediaQuery.of(sheetCtx).viewPadding.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Icon(Icons.local_offer_rounded,
                        size: 20, color: Color(0xFF16A34A)),
                    const SizedBox(width: 8),
                    Text(
                      'Available Offers',
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (coupons.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        Icon(Icons.local_offer_outlined,
                            size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 10),
                        Text(
                          'No offers available right now.',
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: coupons.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final c = coupons[i];
                        final isApplied = couponId == c.id.toString();
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isApplied
                                ? const Color(0xFFE7F8EE)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isApplied
                                  ? const Color(0xFF16A34A)
                                  : Colors.grey.shade300,
                              width: isApplied ? 1.4 : 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.title ?? c.code ?? 'Offer',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    if ((c.subTitle ?? '').isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        c.subTitle!,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        if ((c.code ?? '').isNotEmpty)
                                          _offerChip('CODE ${c.code}',
                                              const Color(0xFF1E40AF)),
                                        if ((c.discountAmount ?? '').isNotEmpty)
                                          _offerChip(
                                              '₹${c.discountAmount} OFF',
                                              const Color(0xFF16A34A)),
                                        if ((c.minAmount ?? '').isNotEmpty)
                                          _offerChip(
                                              'Min ₹${c.minAmount}',
                                              Colors.grey.shade700),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    if (isApplied) {
                                      couponId = '';
                                      couponname = '';
                                      couponAmt = 0;
                                    } else {
                                      couponId = c.id?.toString() ?? '';
                                      couponname =
                                          c.code ?? c.title ?? '';
                                      couponAmt = int.tryParse(
                                              c.discountAmount ?? '0') ??
                                          0;
                                    }
                                  });
                                  setSheetState(() {});
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: isApplied
                                      ? Colors.red
                                      : const Color(0xFF16A34A),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                ),
                                child: Text(
                                  isApplied ? 'Remove' : 'Apply',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF6C945),
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  Widget _offerChip(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      );

  Widget _buildTopRouteCard(ColorNotifier notifier) {
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        onTap: () => Get.offAll(BottomNavBarScreen()),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(50),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: notifier.containercolore.withOpacity(0.92),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.10),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: Image(
                  image: const AssetImage("assets/arrow-left.png"),
                  height: 18,
                  color: notifier.textColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context,
      {required String label,
      required String iconPath,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 10.0),
        decoration: BoxDecoration(
          color: Colors.grey[200], // Light grey background
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Image.asset(
                  iconPath, // Your icon asset
                  height: 20,
                  width: 20,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 8.0),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
            Icon(Icons.arrow_forward_ios, color: Colors.grey, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceChip(int price,
      {bool isDefault = false,
      required VoidCallback onTap,
      required int selectedPrice}) {
    bool isSelected = selectedPrice == price;
    Color backgroundColor =
        isDefault == true ? theamcolor : theamcolor.withOpacity(0.1);
    Color textColor = isSelected ? Colors.black : Colors.black;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(right: 8),
        // padding: EdgeInsets.all(8),
        width: 60, // You can adjust size
        height: 60,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(
          price > 0
              ? isDefault == true
                  ? '$price'
                  : '+₹$price'
              : (price == 0 ? '₹$price' : '-₹${price.abs()}'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: isDefault == true ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }

  Widget _courierBoxUI(
      bool selected, notifier, Color theamcolore, dynamic price, dynamic time) {
    final num numPrice =
        price is num ? price : (double.tryParse(price.toString()) ?? 0);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: Get.width,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: notifier.containercolore,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected
              ? const Color(0xFFF6C945)
              : notifier.isDark
                  ? Colors.white.withOpacity(0.06)
                  : Colors.grey.shade200,
          width: selected ? 2 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Courier image container
          Container(
            width: 90,
            height: 60,
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFFF6C945).withOpacity(0.10)
                  : notifier.isDark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Image.asset(
              'assets/images/courier.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Icon(Icons.local_shipping_outlined,
                    size: 36, color: Colors.grey.shade400);
              },
            ),
          ),
          const SizedBox(width: 14),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Name + Express tag
                Row(
                  children: [
                    Text(
                      'Courier',
                      style: TextStyle(
                        color: notifier.textColor,
                        fontSize: 18,
                        fontFamily: AppFonts.fontFamily,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6C945),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Express',
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 11,
                          fontFamily: AppFonts.fontFamily,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                // Subtitle: parcel icon · time away
                Row(
                  children: [
                    // Icon(Icons.inventory_2_outlined,
                    //     size: 13, color: Colors.grey.shade500),
                    // const SizedBox(width: 3),
                    // Text(
                    //   'Fast parcel delivery',
                    //   style: TextStyle(
                    //     color: Colors.grey.shade500,
                    //     fontSize: 13,
                    //     fontFamily: AppFonts.fontFamily,
                    //     fontWeight: FontWeight.w500,
                    //   ),
                    // ),
                    // Padding(
                    //   padding: const EdgeInsets.symmetric(horizontal: 6),
                    //   child: Text(
                    //     '·',
                    //     style: TextStyle(
                    //       color: Colors.grey.shade400,
                    //       fontSize: 16,
                    //       fontWeight: FontWeight.w600,
                    //     ),
                    //   ),
                    // ),
                    Text(
                      '$time min away',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 13,
                        fontFamily: AppFonts.fontFamily,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Drop: $time min',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 13,
                    fontFamily: AppFonts.fontFamily,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Price column
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "$currencyy$price",
                textAlign: TextAlign.right,
                style: TextStyle(
                  color:
                      selected ? const Color(0xFFF6C945) : notifier.textColor,
                  fontSize: 22,
                  fontFamily: AppFonts.fontFamily,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.5,
                  height: 1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                "$currencyy${(numPrice * 1.2).toInt()}",
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 13,
                  fontFamily: AppFonts.fontFamily,
                  fontWeight: FontWeight.w400,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper method to get vehicle tag (Popular/Fastest)
  Widget _breakdownRow(String label, String value, notifier,
      {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
              color: isBold ? notifier.textColor : Colors.grey.shade500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: isBold ? notifier.textColor : notifier.textColor,
            ),
          ),
        ],
      ),
    );
  }

  String? _getVehicleTag(String? vehicleName) {
    if (vehicleName == null) return null;
    String name = vehicleName.toLowerCase();

    // Scooty gets "Fastest" tag (green)
    if (name.contains('scooty') || name.contains('scooter')) {
      return "Fastest".tr;
    }
    // Auto gets "Popular" tag (blue)
    if (name.contains('auto') || name.contains('rickshaw')) {
      return "Popular".tr;
    }

    return null;
  }

  CameraPosition _getAdjustedCameraPosition() {
    // Calculate center point
    double centerLat = (widget.latpic + widget.latdrop) / 2;
    double centerLng = (widget.longpic + widget.longdrop) / 2;

    // Calculate zoom level based on distance between points
    double latDiff = (widget.latdrop - widget.latpic).abs();
    double lngDiff = (widget.longdrop - widget.longpic).abs();
    double maxDiff = max(latDiff, lngDiff);

    // Adjust zoom based on distance (empirical values)
    double zoom = 14.0;
    if (maxDiff > 0.1) zoom = 12.0;
    if (maxDiff > 0.2) zoom = 11.0;
    if (maxDiff > 0.3) zoom = 10.0;

    return CameraPosition(
      target: LatLng(centerLat, centerLng),
      zoom: zoom,
    );
  }
}

// Custom painter for dotted horizontal line
class DottedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade400
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;

    const dashWidth = 4.0;
    const dashSpace = 4.0;
    double startX = 0;

    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, size.height / 2),
        Offset(startX + dashWidth, size.height / 2),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
