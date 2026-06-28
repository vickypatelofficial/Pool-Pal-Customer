// ignore_for_file: avoid_print, unused_field, unused_element, depend_on_referenced_packages
// ignore_for_file: camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables
// ignore_for_file: avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps
// ignore_for_file: prefer_final_fields, unused_import, must_be_immutable, use_super_parameters
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings
// ignore_for_file: unnecessary_string_interpolations, await_only_futures, prefer_const_constructors
// ignore_for_file: avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:poolpal/api_code/ride_details_controller.dart';
import 'package:poolpal/api_model/ride_order_details_model.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/chat_code/chat_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/api_code/review_api_controller.dart';
import 'package:poolpal/api_code/review_data_api_controller.dart';
import 'package:poolpal/app_screen/home_screen.dart' show driver_id;
import 'package:poolpal/api_code/vihical_ride_complete_order_api_controller.dart'
    show ridecompleterequestid;
import 'package:poolpal/utills/socket_service.dart';
import 'package:poolpal/common_code/socket_service.dart' as global_socket;
import 'package:poolpal/common_code/common_flow_screen.dart';
import 'package:poolpal/common_code/please_wait_widget.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:poolpal/api_code/vihical_ride_complete_order_api_controller.dart';
import 'package:poolpal/pdf/ride_completed_pdf.dart';
import 'package:printing/printing.dart';
import 'dart:ui' as ui;

class RideCompletedDetailsScreen extends StatefulWidget {
  final String requestId;
  final String bookingType;

  const RideCompletedDetailsScreen({
    super.key,
    required this.requestId,
    required this.bookingType,
  });

  @override
  State<RideCompletedDetailsScreen> createState() =>
      _RideCompletedDetailsScreenState();
}

class _RideCompletedDetailsScreenState extends State<RideCompletedDetailsScreen>
    with WidgetsBindingObserver {
  final OrderDetailsController _orderDetailsController =
      Get.put(OrderDetailsController());

  String? _userId;
  String? _currency;
  double _userRating = 0;
  bool _hasRated = false;

  // Map related variables
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  BitmapDescriptor? _pickupIcon;
  BitmapDescriptor? _dropIcon;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Register on the global shared socket IMMEDIATELY — before _loadData()
    // completes — so we never miss Ride_Complete_Notify if the backend fires
    // it while _loadData() is still awaiting the API response.
    _registerGlobalRideCompleteListener();
    _loadData().then((_) => _listenForRideComplete());
    _loadCustomMarkers();
  }

  void _registerGlobalRideCompleteListener() {
    global_socket.socket.off('Ride_Complete_Notify');
    global_socket.socket.on('Ride_Complete_Notify', (data) {
      if (!mounted) return;
      final reqId = data?["cart_id"]?.toString() ??
          data?["request_id"]?.toString() ??
          widget.requestId;
      final dId = data?["d_id"]?.toString() ??
          data?["driver_id"]?.toString() ??
          driver_id;
      ridecompleterequestid = reqId;
      driver_id = dId;
      Get.offAll(() => BottomNavBarScreen(selectvihical: false));
      Future.delayed(const Duration(milliseconds: 500), () {
        if (reqId.isNotEmpty) {
          rateBottomSheet(requestId: reqId, driverId: dId);
        }
      });
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Reconnect socket and re-check ride status when app returns from bg
      _socketService.connect();
      if (_userId != null) {
        _socketService.joinCustomerRoom(_userId!);
      }
      // Re-fetch order details — status may have changed while backgrounded
      if (_userId != null) {
        _orderDetailsController
            .fetchOrderDetails(
          uid: _userId!,
          orderId: widget.requestId,
          type: widget.bookingType,
        )
            .then((_) {
          if (!mounted) return;
          final data = _orderDetailsController.rideOrderDetails.value?.data;
          // Status 8 = fully settled — show rating
          if (data?.status == '8') {
            final reqId = widget.requestId;
            ridecompleterequestid = reqId;
            Get.offAll(() => BottomNavBarScreen(selectvihical: false));
            Future.delayed(const Duration(milliseconds: 500), () {
              if (reqId.isNotEmpty) {
                rateBottomSheet(requestId: reqId, driverId: driver_id);
              }
            });
          }
          setState(() {});
        });
      }
    }
  }

  final _socketService = SocketService();

  void _listenForRideComplete() {
    _socketService.connect();
    if (_userId != null) {
      _socketService.joinCustomerRoom(_userId!);
    }
    _socketService.onRideComplete((data) {
      if (!mounted) return;
      final reqId = data?["cart_id"]?.toString() ??
          data?["request_id"]?.toString() ??
          widget.requestId;
      final dId = data?["d_id"]?.toString() ??
          data?["driver_id"]?.toString() ??
          driver_id;
      ridecompleterequestid = reqId;
      driver_id = dId;
      Get.offAll(() => BottomNavBarScreen(selectvihical: false));
      Future.delayed(const Duration(milliseconds: 500), () {
        if (reqId.isNotEmpty) {
          rateBottomSheet(requestId: reqId, driverId: dId);
        }
      });
    });
  }

  Future<void> _loadCustomMarkers() async {
    // Load custom marker icons
    _pickupIcon = await _getBitmapDescriptorFromAsset('assets/pickup.png', 80);
    _dropIcon = await _getBitmapDescriptorFromAsset('assets/drop.png', 80);
    if (mounted) setState(() {});
  }

  Future<BitmapDescriptor> _getBitmapDescriptorFromAsset(
      String path, int width) async {
    try {
      ByteData data = await rootBundle.load(path);
      ui.Codec codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetHeight: width,
      );
      ui.FrameInfo fi = await codec.getNextFrame();
      final bytes = (await fi.image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      return BitmapDescriptor.fromBytes(bytes);
    } catch (e) {
      debugPrint("Error loading marker icon: $e");
      return BitmapDescriptor.defaultMarker;
    }
  }

  void _setupMapMarkersAndPolyline() {
    // Get coordinates from API response first, fallback to global variables
    final data = _orderDetailsController.rideOrderDetails.value?.data;
    final mapCoords = data?.mapCoordinates;

    double pickLat = mapCoords?.pickup?.lat ?? latitudepick;
    double pickLng = mapCoords?.pickup?.lng ?? longitudepick;
    double dropLat = mapCoords?.drop?.lat ?? latitudedrop;
    double dropLng = mapCoords?.drop?.lng ?? longitudedrop;

    // Also try to get from trip details address if map_coordinates is not available
    if (pickLat == 0 && data?.tripDetails?.picAddress?.lat != null) {
      pickLat = data!.tripDetails!.picAddress!.lat!;
      pickLng = data.tripDetails!.picAddress!.lng ?? 0;
    }
    if (dropLat == 0 && data?.tripDetails?.dropAddress?.lat != null) {
      dropLat = data!.tripDetails!.dropAddress!.lat!;
      dropLng = data.tripDetails!.dropAddress!.lng ?? 0;
    }

    if (pickLat == 0 || pickLng == 0 || dropLat == 0 || dropLng == 0) {
      debugPrint("Invalid coordinates - cannot setup map");
      return;
    }

    final pickupLatLng = LatLng(pickLat, pickLng);
    final dropLatLng = LatLng(dropLat, dropLng);

    // Create markers
    _markers = {
      Marker(
        markerId: MarkerId('pickup'),
        position: pickupLatLng,
        icon: _pickupIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: InfoWindow(title: 'Pickup'),
      ),
      Marker(
        markerId: MarkerId('drop'),
        position: dropLatLng,
        icon: _dropIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: InfoWindow(title: 'Drop'),
      ),
    };

    // Create curved arc polyline
    _polylines = {
      Polyline(
        polylineId: PolylineId('route_arc'),
        points: _createArcPoints(pickupLatLng, dropLatLng),
        color: Color(0xFFE7C334),
        width: 4,
        patterns: [PatternItem.dash(20), PatternItem.gap(10)],
      ),
    };

    setState(() {});

    // Fit bounds to show both markers
    _fitMapBounds(pickupLatLng, dropLatLng);
  }

  List<LatLng> _createArcPoints(LatLng start, LatLng end) {
    List<LatLng> points = [];

    // Calculate midpoint
    double midLat = (start.latitude + end.latitude) / 2;
    double midLng = (start.longitude + end.longitude) / 2;

    // Calculate distance between points
    double latDiff = end.latitude - start.latitude;
    double lngDiff = end.longitude - start.longitude;
    double distance = math.sqrt(latDiff * latDiff + lngDiff * lngDiff);

    // Calculate perpendicular offset for arc height (30% of distance)
    double arcHeight = distance * 0.3;

    // Perpendicular direction (rotate 90 degrees)
    double perpLat = -lngDiff / distance * arcHeight;
    double perpLng = latDiff / distance * arcHeight;

    // Control point for the arc (offset from midpoint)
    double controlLat = midLat + perpLat;
    double controlLng = midLng + perpLng;

    // Generate points along the quadratic bezier curve
    int numPoints = 50;
    for (int i = 0; i <= numPoints; i++) {
      double t = i / numPoints;

      // Quadratic bezier formula: B(t) = (1-t)²P0 + 2(1-t)tP1 + t²P2
      double lat = math.pow(1 - t, 2) * start.latitude +
          2 * (1 - t) * t * controlLat +
          math.pow(t, 2) * end.latitude;
      double lng = math.pow(1 - t, 2) * start.longitude +
          2 * (1 - t) * t * controlLng +
          math.pow(t, 2) * end.longitude;

      points.add(LatLng(lat, lng));
    }

    return points;
  }

  void _fitMapBounds(LatLng pickup, LatLng drop) {
    if (_mapController == null) return;

    // Calculate bounds
    double minLat = math.min(pickup.latitude, drop.latitude);
    double maxLat = math.max(pickup.latitude, drop.latitude);
    double minLng = math.min(pickup.longitude, drop.longitude);
    double maxLng = math.max(pickup.longitude, drop.longitude);

    // Add padding for arc
    double latPadding = (maxLat - minLat) * 0.4;
    double lngPadding = (maxLng - minLng) * 0.2;

    // Minimum padding
    if (latPadding < 0.005) latPadding = 0.005;
    if (lngPadding < 0.005) lngPadding = 0.005;

    final bounds = LatLngBounds(
      southwest: LatLng(minLat - lngPadding, minLng - lngPadding),
      northeast: LatLng(maxLat + latPadding, maxLng + lngPadding),
    );

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 30),
    );
  }

  Future<void> _loadData() async {
    debugPrint("++++++++RideCompletedDetailsScreen _loadData++++++++");
    debugPrint("widget.requestId: ${widget.requestId}");
    debugPrint("widget.bookingType: ${widget.bookingType}");

    final preferences = await SharedPreferences.getInstance();
    final uid = preferences.getString("userLogin");
    final currency = preferences.getString("currenci");

    debugPrint("uid from prefs: $uid");

    if (uid != null) {
      final decodeUid = jsonDecode(uid);
      _userId = decodeUid['id'].toString();
      _currency = currency != null ? jsonDecode(currency) : '₹';

      debugPrint(
          "Calling fetchOrderDetails with uid: $_userId, orderId: ${widget.requestId}, type: ${widget.bookingType}");

      final result = await _orderDetailsController.fetchOrderDetails(
        uid: _userId!,
        orderId: widget.requestId,
        type: widget.bookingType,
      );
      debugPrint("++++++++result+++++++++");
      debugPrint("$result");
      if (mounted) {
        setState(() {});
        _showCashPaymentPopupIfNeeded();
      }
    } else {
      debugPrint("uid is null - cannot load order details");
    }
  }

  void _showCashPaymentPopupIfNeeded() {
    final data = _orderDetailsController.rideOrderDetails.value?.data;
    if (data == null) return;

    final methodId = data.paymentMethod?.id.toString();
    final methodName = data.paymentMethod?.name ?? '';
    // Skip: online (1), postpaid (9), wallet by ID (12) or name, and unknown
    final isWallet = methodName.toLowerCase().contains('wallet') || methodId == '12';
    if (methodId == '1' || methodId == '9' || methodId == null || isWallet) return;

    final amount = data.paymentDetails?.finalPaidAmount ?? 0.0;
    final currency = _currency ?? '₹';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showGeneralDialog(
        context: context,
        barrierDismissible: false,
        barrierLabel: 'CashPayment',
        barrierColor: Colors.black54,
        transitionDuration: const Duration(milliseconds: 350),
        transitionBuilder: (context, anim1, anim2, child) {
          return ScaleTransition(
            scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack),
            child: FadeTransition(opacity: anim1, child: child),
          );
        },
        pageBuilder: (context, _, __) {
          return Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 36),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 40,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Icon with gradient background
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF6C945), Color(0xFFE7BA34)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFFE7BA34).withValues(alpha: 0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.payments_rounded,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Title
                    Text(
                      'Pay via $methodName',
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1A1A1A),
                        letterSpacing: -0.5,
                        height: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 8),

                    // Subtitle
                    Text(
                      'Please pay the amount to your captain',
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 14,
                        color: Colors.grey.shade500,
                        height: 1.5,
                        letterSpacing: -0.2,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 20),

                    // Amount
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFE7BA34).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        '$currency $amount',
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1A1A1A),
                          letterSpacing: -0.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Got it button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1A1A1A),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Got it',
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _socketService.removeRideListeners();
    global_socket.socket.off('Ride_Complete_Notify');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (_) => Get.offAll(
          () => BottomNavBarScreen(selectvihical: false, initialIndex: 0)),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Obx(() {
          if (_orderDetailsController.isLoading.value) {
            return Center(child: PleaseWaitWidget(textColor: Colors.black87));
          }

          final data = _orderDetailsController.rideOrderDetails.value?.data;
          if (data == null) {
            return SafeArea(
              child: Column(
                children: [
                  _buildHeader(context),
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Unable to load ride details',
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                          SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                onPressed: () => _loadData(),
                                icon: Icon(Icons.refresh, size: 20),
                                label: Text('Retry'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xFFE7C334),
                                  foregroundColor: Color(0xFF1F2937),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              SizedBox(width: 16),
                              OutlinedButton(
                                onPressed: () {
                                  Get.offAll(() => BottomNavBarScreen(
                                      selectvihical: false, initialIndex: 0));
                                },
                                child: Text('Go Home'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Color(0xFF1F2937),
                                  side: BorderSide(color: Color(0xFF6B7280)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(context),
                        _buildRideImage(),
                        _buildRideCompletedSection(data),
                        _buildMapSection(),
                        _buildDriverDetails(data),
                        _buildRideSummary(data),
                        _buildPaymentDetails(data),
                        // _buildRatingSection(data),
                        SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
                _buildBottomButtons(),
                SizedBox(height: 64),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              // Navigate to home since Get.offAll was used to get here
              Get.offAll(() =>
                  BottomNavBarScreen(selectvihical: false, initialIndex: 0));
            },
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.arrow_back, color: Colors.black),
            ),
          ),
          Expanded(
            child: Text(
              'Ride Details',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.55,
                height: 1.02,
                color: Colors.black,
              ),
            ),
          ),
          SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildRideImage() {
    return Container(
      height: 180,
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Center(
        child: Image.asset(
          'assets/images/ride_Completed.gif',
          height: 160,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(
            Icons.directions_car,
            size: 100,
            color: Colors.grey.shade300,
          ),
        ),
      ),
    );
  }

  Widget _buildRideCompletedSection(RideData data) {
    final tripDetails = data.tripDetails;
    final pickupTitle = tripDetails?.picAddress?.title ?? 'Pickup';
    final pickupSubtitle = tripDetails?.picAddress?.subtitle ?? '';
    final dropTitle = tripDetails?.dropAddress?.title ?? 'Drop';
    final dropSubtitle = tripDetails?.dropAddress?.subtitle ?? '';
    final distance = tripDetails?.totalDistanceKm?.toStringAsFixed(1) ?? '0';
    final duration = tripDetails?.totalTimeMinutes;
    final durationText = duration != null
        ? '${(duration.hours ?? 0) > 0 ? '${duration.hours}h ' : ''}${duration.minutes ?? 0} min'
        : '0 min';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Ride is Completed',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              letterSpacing: -0.55,
              height: 1.02,
              color: notifier.textColor,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          // Route card
          Container(
            decoration: BoxDecoration(
              color: notifier.isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: notifier.isDark
                    ? Colors.white.withOpacity(0.06)
                    : Colors.grey.shade200,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(notifier.isDark ? 0.2 : 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Column(
                    children: [
                      // Pickup row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              const SizedBox(height: 3),
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: Colors.green[600],
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pickup',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: notifier.isDark
                                        ? Colors.white38
                                        : Colors.grey.shade500,
                                    fontFamily: AppFonts.fontFamily,
                                    letterSpacing: -0.1,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  pickupTitle,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: notifier.textColor,
                                    fontFamily: AppFonts.fontFamily,
                                    height: 1.3,
                                  ),
                                ),
                                if (pickupSubtitle.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    pickupSubtitle,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w400,
                                      color: notifier.isDark
                                          ? Colors.white54
                                          : Colors.grey.shade600,
                                      fontFamily: AppFonts.fontFamily,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      // Connector line
                      Row(
                        children: [
                          SizedBox(
                            width: 10,
                            child: Center(
                              child: Container(
                                width: 1.5,
                                height: 20,
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                color: Colors.grey.withOpacity(0.3),
                              ),
                            ),
                          ),
                        ],
                      ),
                      // Drop row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              const SizedBox(height: 3),
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF6C945),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Drop-off',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: notifier.isDark
                                        ? Colors.white38
                                        : Colors.grey.shade500,
                                    fontFamily: AppFonts.fontFamily,
                                    letterSpacing: -0.1,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  dropTitle,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: notifier.textColor,
                                    fontFamily: AppFonts.fontFamily,
                                    height: 1.3,
                                  ),
                                ),
                                if (dropSubtitle.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    dropSubtitle,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w400,
                                      color: notifier.isDark
                                          ? Colors.white54
                                          : Colors.grey.shade600,
                                      fontFamily: AppFonts.fontFamily,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Footer with distance & time
                Container(
                  height: 1,
                  color: notifier.isDark
                      ? Colors.white.withOpacity(0.06)
                      : Colors.grey.shade100,
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.navigation_rounded,
                          size: 14, color: Color(0xFFF6C945)),
                      const SizedBox(width: 5),
                      Text(
                        '$distance km',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: notifier.textColor,
                          fontFamily: AppFonts.fontFamily,
                        ),
                      ),
                      Container(
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: const BoxDecoration(
                          color: Colors.grey,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const Icon(Icons.access_time_rounded,
                          size: 14, color: Color(0xFFF6C945)),
                      const SizedBox(width: 5),
                      Text(
                        durationText,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: notifier.textColor,
                          fontFamily: AppFonts.fontFamily,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildMapSection() {
    // Get coordinates from API response first, fallback to global variables
    final data = _orderDetailsController.rideOrderDetails.value?.data;
    final mapCoords = data?.mapCoordinates;

    double pickLat = mapCoords?.pickup?.lat ?? latitudepick;
    double pickLng = mapCoords?.pickup?.lng ?? longitudepick;
    double dropLat = mapCoords?.drop?.lat ?? latitudedrop;
    double dropLng = mapCoords?.drop?.lng ?? longitudedrop;

    // Also try to get from trip details address if map_coordinates is not available
    if (pickLat == 0 && data?.tripDetails?.picAddress?.lat != null) {
      pickLat = data!.tripDetails!.picAddress!.lat!;
      pickLng = data.tripDetails!.picAddress!.lng ?? 0;
    }
    if (dropLat == 0 && data?.tripDetails?.dropAddress?.lat != null) {
      dropLat = data!.tripDetails!.dropAddress!.lat!;
      dropLng = data.tripDetails!.dropAddress!.lng ?? 0;
    }

    // Check if we have valid coordinates
    final hasValidCoords =
        pickLat != 0 && pickLng != 0 && dropLat != 0 && dropLng != 0;

    final initialPosition = hasValidCoords
        ? LatLng((pickLat + dropLat) / 2, (pickLng + dropLng) / 2)
        : LatLng(17.3850, 78.4867);

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16),
      height: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.grey.shade200,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: GoogleMap(
          initialCameraPosition: CameraPosition(
            target: initialPosition,
            zoom: 12,
          ),
          markers: _markers,
          polylines: _polylines,
          mapType: MapType.normal,
          zoomControlsEnabled: false,
          scrollGesturesEnabled: false,
          zoomGesturesEnabled: false,
          rotateGesturesEnabled: false,
          tiltGesturesEnabled: false,
          myLocationButtonEnabled: false,
          myLocationEnabled: false,
          onMapCreated: (GoogleMapController controller) {
            _mapController = controller;
            // Setup markers and polyline after map is created
            Future.delayed(Duration(milliseconds: 500), () {
              _setupMapMarkersAndPolyline();
            });
          },
        ),
      ),
    );
  }

  Widget _buildDriverDetails(RideData data) {
    final driver = data.driver;
    final vehicle = data.vehicle;
    final driverName = driver?.name ?? 'Driver';
    final driverImage = driver?.profileImage ?? '';
    final driverRating = driver?.rating ?? 0.0;
    final driverPhone = driver?.phone ?? '';
    final vehicleName = vehicle?.name ?? 'Vehicle';
    final vehicleNumber = vehicle?.number ?? '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Driver Details',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              letterSpacing: -0.55,
              height: 1.02,
              color: const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                // Avatar with online dot
                Stack(
                  children: [
                    ClipOval(
                      child: driverImage.isNotEmpty
                          ? Image.network(
                              driverImage,
                              height: 44,
                              width: 44,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                height: 44,
                                width: 44,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.person,
                                    color: Colors.grey[500], size: 24),
                              ),
                            )
                          : Container(
                              height: 44,
                              width: 44,
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.person,
                                  color: Colors.grey[500], size: 24),
                            ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                // Name + rating + car
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        driverName,
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          letterSpacing: -0.3,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          if (driverRating > 0) ...[
                            Icon(Icons.star_rounded,
                                size: 13, color: Colors.amber[600]),
                            const SizedBox(width: 2),
                            Text(
                              driverRating.toStringAsFixed(1),
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text('·',
                                style: TextStyle(color: Colors.grey[400])),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              vehicleName,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Plate badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.grey[300]!, width: 1),
                  ),
                  child: Text(
                    vehicleNumber,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      letterSpacing: 0.8,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.grey[800],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Call button
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _callDriver(driverPhone),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7C334).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.call_rounded,
                        color: Color(0xFFE7C334), size: 18),
                  ),
                ),
                const SizedBox(width: 6),
                // Chat button
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _openChat(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.chat_bubble_outline_rounded,
                        color: Colors.grey[700], size: 18),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRideSummary(RideData data) {
    final tripDetails = data.tripDetails;
    final distance = tripDetails?.totalDistanceKm?.toStringAsFixed(1) ?? '0';
    final duration = tripDetails?.totalTimeMinutes;
    final durationText = duration != null
        ? '${(duration.hours ?? 0) * 60 + (duration.minutes ?? 0)} minutes'
        : '0 minutes';
    final startTime = tripDetails?.startTime;
    final dateText = startTime != null ? (startTime) : 'N/A';
    final vehicleName = data.vehicle?.name ?? 'Vehicle';

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ride Summary',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              letterSpacing: -0.55,
              height: 1.02,
              color: Color(0xFF6B7280),
            ),
          ),
          SizedBox(height: 12),
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Color(0xFFE5E7EB)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x0C000000),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildSummaryRow(
                    'Ride ID', '#PL${data.requestId ?? data.orderId}'),
                SizedBox(height: 12),
                _buildSummaryRow('Date', dateText),
                SizedBox(height: 12),
                _buildSummaryRow('Duration', durationText),
                SizedBox(height: 12),
                _buildSummaryRow('Distance', '$distance km'),
                SizedBox(height: 12),
                _buildSummaryRow('Vehicle Type', vehicleName),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Color(0xFF4B5563),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF111827),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentDetails(RideData data) {
    final payment = data.paymentDetails;
    final baseFare = payment?.baseFare ?? 0;
    final waitTimeFee = payment?.waitTimeFee ?? 0;
    final platformFee = payment?.platformFee ?? 0;
    final tip = payment?.tip ?? 0;
    final rideGstAmount = payment?.rideGstAmount ?? 0;
    final rideGstPercent = payment?.rideGstPercent ?? 0;
    final rideCgst = payment?.rideCgst ?? 0;
    final rideSgst = payment?.rideSgst ?? 0;
    final userPlatformGstAmount = payment?.userPlatformGstAmount ?? 0;
    final userPlatformGstPercent = payment?.userPlatformGstPercent ?? 0;
    final userPlatformCgst = payment?.userPlatformCgst ?? 0;
    final userPlatformSgst = payment?.userPlatformSgst ?? 0;
    final weatherSurcharge = payment?.weatherSurcharge ?? 0;
    final weightSurcharge = payment?.weightSurcharge ?? 0;
    final couponDiscount = payment?.couponDiscount ?? 0;
    final walletPayment = payment?.walletPayment ?? 0;
    final dropChange = payment?.dropChangeInfo;
    // Status '8' = fully settled. Anything earlier means the driver hasn't
    // confirmed cash collection yet — wallet payments are auto-deducted, so
    // the pending state only applies to cash/online manual collection.
    final isSettled = (data.status ?? '') == '8';
    // Use backend-calculated total directly (prefer customer_pays → final_paid_amount → total_fare)
    final total = payment?.customerPays ?? payment?.finalPaidAmount ?? payment?.totalFare ?? 0;
    final paymentMethod = data.paymentMethod?.name ?? 'Cash';
    final isWalletPayment = paymentMethod.toLowerCase().contains('wallet') ||
        data.paymentMethod?.id == '12';
    final currency = _currency ?? '₹';

    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payment Details',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              letterSpacing: -0.55,
              height: 1.02,
              color: Color(0xFF6B7280),
            ),
          ),
          SizedBox(height: 12),
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                _buildPaymentRow(
                    'Base Fare', '$currency${baseFare.toStringAsFixed(2)}'),
                if (waitTimeFee > 0) ...[
                  SizedBox(height: 10),
                  _buildPaymentRow('Waiting Charges',
                      '$currency${waitTimeFee.toStringAsFixed(2)}'),
                ],
                SizedBox(height: 10),
                _buildPaymentRow('Platform Fee',
                    '$currency${platformFee.toStringAsFixed(2)}'),
                if (rideGstAmount > 0) ...[
                  SizedBox(height: 10),
                  _buildPaymentRow(
                    rideGstPercent > 0
                        ? 'Ride GST (${rideGstPercent.toStringAsFixed(1)}%)'
                        : 'Ride GST',
                    '$currency${rideGstAmount.toStringAsFixed(2)}',
                  ),
                ],
                if (rideCgst > 0) ...[
                  SizedBox(height: 6),
                  _buildPaymentRow(
                    rideGstPercent > 0
                        ? '  CGST (${(rideGstPercent / 2).toStringAsFixed(1)}%)'
                        : '  CGST',
                    '$currency${rideCgst.toStringAsFixed(2)}',
                    isSubRow: true,
                  ),
                ],
                if (rideSgst > 0) ...[
                  SizedBox(height: 6),
                  _buildPaymentRow(
                    rideGstPercent > 0
                        ? '  SGST (${(rideGstPercent / 2).toStringAsFixed(1)}%)'
                        : '  SGST',
                    '$currency${rideSgst.toStringAsFixed(2)}',
                    isSubRow: true,
                  ),
                ],
                if (userPlatformGstAmount > 0) ...[
                  SizedBox(height: 10),
                  _buildPaymentRow(
                    userPlatformGstPercent > 0
                        ? 'Platform GST (${userPlatformGstPercent.toStringAsFixed(1)}%)'
                        : 'Platform GST',
                    '$currency${userPlatformGstAmount.toStringAsFixed(2)}',
                  ),
                ],
                if (userPlatformCgst > 0) ...[
                  SizedBox(height: 6),
                  _buildPaymentRow(
                    userPlatformGstPercent > 0
                        ? '  CGST (${(userPlatformGstPercent / 2).toStringAsFixed(1)}%)'
                        : '  CGST',
                    '$currency${userPlatformCgst.toStringAsFixed(2)}',
                    isSubRow: true,
                  ),
                ],
                if (userPlatformSgst > 0) ...[
                  SizedBox(height: 6),
                  _buildPaymentRow(
                    userPlatformGstPercent > 0
                        ? '  SGST (${(userPlatformGstPercent / 2).toStringAsFixed(1)}%)'
                        : '  SGST',
                    '$currency${userPlatformSgst.toStringAsFixed(2)}',
                    isSubRow: true,
                  ),
                ],
                if (weatherSurcharge > 0) ...[
                  SizedBox(height: 10),
                  _buildPaymentRow('Weather Surcharge',
                      '$currency${weatherSurcharge.toStringAsFixed(2)}'),
                ],
                if (weightSurcharge > 0) ...[
                  SizedBox(height: 10),
                  _buildPaymentRow('Weight Surcharge',
                      '$currency${weightSurcharge.toStringAsFixed(2)}'),
                ],
                if (tip > 0) ...[
                  SizedBox(height: 10),
                  _buildPaymentRow('Tip', '$currency${tip.toStringAsFixed(2)}'),
                ],
                if (couponDiscount > 0) ...[
                  SizedBox(height: 10),
                  _buildPaymentRow(
                    'Coupon Discount',
                    '-$currency${couponDiscount.toStringAsFixed(2)}',
                    isDiscount: true,
                  ),
                ],
                if (walletPayment > 0) ...[
                  SizedBox(height: 10),
                  _buildPaymentRow(
                    'Wallet Used',
                    '-$currency${walletPayment.toStringAsFixed(2)}',
                    isDiscount: true,
                  ),
                ],
                if (dropChange != null && (dropChange.dropChanged ?? 0) == 1) ...[
                  SizedBox(height: 12),
                  _buildDropChangeNotice(dropChange, currency),
                ],
                SizedBox(height: 12),
                Divider(color: Color(0xFFE5E7EB)),
                SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total',
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    Text(
                      '$currency${total.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.55,
                        height: 1.02,
                        color: Color(0xFF111827),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                Builder(builder: (_) {
                  // Three visual states:
                  //   1. Wallet (always auto-settled)            → green / wallet icon / "Paid with Wallet"
                  //   2. Cash or online, settled (status == '8') → green / check icon / "Paid with X"
                  //   3. Cash or online, pending                 → amber / hourglass / "Pay ₹X to the driver"
                  final paid = isWalletPayment || isSettled;
                  final bgColor = paid
                      ? const Color(0xFFDCFCE7) // green-100
                      : const Color(0xFFFEF3C7); // amber-100
                  final fgColor = paid
                      ? const Color(0xFF16A34A) // green-600
                      : const Color(0xFFD97706); // amber-600
                  final icon = isWalletPayment
                      ? Icons.account_balance_wallet_rounded
                      : paid
                          ? Icons.check_circle_rounded
                          : Icons.hourglass_top_rounded;
                  final label = isWalletPayment
                      ? 'Paid with Wallet'.tr
                      : paid
                          ? '${'Paid with'.tr} $paymentMethod'
                          : '${'Pay'.tr} ${_currency ?? '₹'}${total.toStringAsFixed(2)} ${'to the driver'.tr}';
                  return Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(icon, size: 16, color: fgColor),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          label,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: fgColor,
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropChangeNotice(DropChangeInfo info, String currency) {
    final extra = info.extraFare ?? 0;
    final isMidtripCancel = (info.direction ?? '') == 'midtrip_cancel';
    final isBeyond = !isMidtripCancel &&
        ((info.direction ?? '') == 'beyond_destination' || extra > 0);
    final isEarly = !isMidtripCancel &&
        ((info.direction ?? '') == 'early_end' || extra < 0);
    final absExtra = extra.abs();
    final origFare = info.originalFinalPrice ?? 0;
    final newFare = info.newFinalPrice ?? 0;

    final accent = isMidtripCancel
        ? const Color(0xFFB91C1C) // red-700
        : isBeyond
            ? const Color(0xFFB45309)
            : isEarly
                ? const Color(0xFF15803D)
                : const Color(0xFF4B5563);
    final bg = isMidtripCancel
        ? const Color(0xFFFEF2F2) // red-50
        : isBeyond
            ? const Color(0xFFFFFBEB)
            : isEarly
                ? const Color(0xFFF0FDF4)
                : const Color(0xFFF9FAFB);

    final headline = isMidtripCancel
        ? 'Ride cancelled mid-trip'.tr
        : isEarly
            ? 'Ride ended before destination'.tr
            : isBeyond
                ? 'Travelled beyond destination'.tr
                : 'Drop Location Changed'.tr;
    final highlightLabel = isMidtripCancel
        ? 'Cancellation charge'.tr
        : isEarly
            ? 'Fare reduced by'.tr
            : isBeyond
                ? 'Extra fare'.tr
                : 'Difference'.tr;
    // For midtrip cancel: distance covered (tot_km from server, in km).
    // For drop change: straight-line distance from original drop (in m).
    final coveredKm = info.distanceCoveredKm ?? 0;
    final distM = info.distanceFromOriginalDropM ?? 0;
    final distText = isMidtripCancel
        ? '${coveredKm.toStringAsFixed(1)} km'
        : (distM >= 1000
            ? '${(distM / 1000).toStringAsFixed(1)} km'
            : '$distM m');
    final distanceLabel = isMidtripCancel
        ? 'Distance covered'.tr
        : isEarly
            ? 'Distance not travelled'.tr
            : isBeyond
                ? 'Distance beyond drop'.tr
                : 'Distance from original drop'.tr;
    final origTitle = info.originalDropTitle ?? '';

    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Headline row — uses the client's phrasing for the early-end case.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isMidtripCancel
                    ? Icons.cancel_outlined
                    : isEarly
                        ? Icons.savings_rounded
                        : isBeyond
                            ? Icons.alt_route
                            : Icons.info_outline,
                size: 16,
                color: accent,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  headline,
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          // Original (strikethrough) → New fare comparison
          if (origFare > 0) ...[
            Row(
              children: [
                Text(
                  '$currency${origFare.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                SizedBox(width: 6),
                Icon(Icons.arrow_forward_rounded,
                    size: 12, color: Color(0xFF6B7280)),
                SizedBox(width: 6),
                Text(
                  '$currency${newFare.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ],
            ),
            SizedBox(height: 6),
          ],
          // Prominent savings / extra-fare row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                highlightLabel,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
              Text(
                isMidtripCancel
                    ? '$currency${newFare.toStringAsFixed(2)}'
                    : '${isEarly ? '-' : '+'}$currency${absExtra.toStringAsFixed(2)}',
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          if (!isMidtripCancel && origTitle.isNotEmpty) ...[
            Text(
              '${'Original Destination'.tr}: $origTitle',
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 11.5,
                color: Color(0xFF4B5563),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 2),
          ],
          Text(
            '$distanceLabel: $distText',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 11.5,
              color: Color(0xFF4B5563),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentRow(String label, String value,
      {bool isDiscount = false, bool isSubRow = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: isSubRow ? 12 : 13,
              fontWeight: FontWeight.w400,
              color: isSubRow ? Color(0xFF9CA3AF) : Color(0xFF4B5563),
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: isSubRow ? 12 : 13,
            fontWeight: isSubRow ? FontWeight.w400 : FontWeight.w600,
            color: isDiscount
                ? Color(0xFF16A34A)
                : isSubRow
                    ? Color(0xFF9CA3AF)
                    : Color(0xFF111827),
          ),
        ),
      ],
    );
  }

  Widget _buildRatingSection(RideData data) {
    final driverId = data.driver?.id ?? '';
    final driverName = data.driver?.name ?? 'Driver';
    final driverImage = data.driver?.profileImage ?? '';
    final requestId = data.requestId?.toString() ?? widget.requestId;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rate Your Ride',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              letterSpacing: -0.55,
              height: 1.02,
              color: const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: _hasRated
                ? Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7C334).withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.star_rounded,
                            color: Color(0xFFE7C334), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Thanks for your feedback!',
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: List.generate(5, (i) {
                                return Icon(
                                  i < _userRating.round()
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  color: const Color(0xFFE7C334),
                                  size: 16,
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      // Driver avatar
                      ClipOval(
                        child: driverImage.isNotEmpty
                            ? Image.network(
                                driverImage,
                                height: 44,
                                width: 44,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  height: 44,
                                  width: 44,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.person,
                                      color: Colors.grey[500], size: 24),
                                ),
                              )
                            : Container(
                                height: 44,
                                width: 44,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.person,
                                    color: Colors.grey[500], size: 24),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'How was your ride with $driverName?',
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF111827),
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 6),
                            // Tappable stars for quick preview
                            RatingBar(
                              initialRating: _userRating == 0 ? 4 : _userRating,
                              minRating: 1,
                              direction: Axis.horizontal,
                              itemCount: 5,
                              allowHalfRating: false,
                              itemSize: 26,
                              ratingWidget: RatingWidget(
                                full: const Icon(Icons.star_rounded,
                                    color: Color(0xFFE7C334)),
                                half: const Icon(Icons.star_half_rounded,
                                    color: Color(0xFFE7C334)),
                                empty: Icon(Icons.star_outline_rounded,
                                    color: Colors.grey[300]),
                              ),
                              itemPadding:
                                  const EdgeInsets.symmetric(horizontal: 1),
                              onRatingUpdate: (rating) {
                                setState(() => _userRating = rating);
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Rate Now button
                      GestureDetector(
                        onTap: () => _openRatingSheet(
                          driverId: driverId,
                          driverName: driverName,
                          driverImage: driverImage,
                          requestId: requestId,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7C334),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Rate Now',
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _openRatingSheet({
    required String driverId,
    required String driverName,
    required String driverImage,
    required String requestId,
  }) async {
    final DriverReviewDetailApiController reviewCtrl =
        Get.put(DriverReviewDetailApiController());
    final ReviewDataApiController reviewDataCtrl =
        Get.put(ReviewDataApiController());

    // Reset loading state so the sheet shows the loader initially
    reviewDataCtrl.isLoading = true;
    reviewDataCtrl.update();
    reviewDataCtrl.reviewdataApi();

    double localRating = _userRating > 0 ? _userRating : 4.0;
    List reviewids = [];
    bool isSubmitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return GetBuilder<ReviewDataApiController>(
            builder: (rdCtrl) {
              if (rdCtrl.isLoading) {
                return const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final reviewList = rdCtrl.reviewDataApiModel?.reviewList ?? [];
              return SizedBox(
                height: MediaQuery.of(context).size.height * 0.9,
                child: Column(
                  children: [
                    // Handle bar
                    Container(
                      margin: const EdgeInsets.only(top: 12, bottom: 4),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    // Header
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(ctx),
                            child: const Icon(Icons.close, size: 24),
                          ),
                          const Expanded(
                            child: Text(
                              'Rate Your Ride',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                              ),
                            ),
                          ),
                          const SizedBox(width: 24),
                        ],
                      ),
                    ),
                    // Scrollable content
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            const SizedBox(height: 16),
                            // Driver photo
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: const Color(0xFFE7C334), width: 3),
                              ),
                              child: ClipOval(
                                child: driverImage.isNotEmpty
                                    ? Image.network(driverImage,
                                        height: 80,
                                        width: 80,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            _avatarPlaceholder())
                                    : _avatarPlaceholder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              driverName,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'How was your ride?',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E2A3A),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Your feedback helps us improve the experience',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                color: Colors.grey[500],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            // Stars
                            RatingBar(
                              initialRating: localRating,
                              minRating: 1,
                              direction: Axis.horizontal,
                              itemCount: 5,
                              allowHalfRating: false,
                              ratingWidget: RatingWidget(
                                full: const Icon(Icons.star_rounded,
                                    color: Color(0xFFE7C334), size: 44),
                                half: const Icon(Icons.star_half_rounded,
                                    color: Color(0xFFE7C334), size: 44),
                                empty: Icon(Icons.star_outline_rounded,
                                    color: Colors.grey[300], size: 44),
                              ),
                              itemPadding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              onRatingUpdate: (r) =>
                                  setSheetState(() => localRating = r),
                            ),
                            const SizedBox(height: 28),
                            // Tags
                            if (reviewList.isNotEmpty) ...[
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'What went well?',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: reviewList.map((r) {
                                  final selected = reviewids.contains(r.id);
                                  return GestureDetector(
                                    onTap: () => setSheetState(() {
                                      selected
                                          ? reviewids.remove(r.id)
                                          : reviewids.add(r.id);
                                    }),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 9),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? const Color(0xFFE7C334)
                                                .withOpacity(0.12)
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(24),
                                        border: Border.all(
                                          color: selected
                                              ? const Color(0xFFE7C334)
                                              : Colors.grey[300]!,
                                          width: selected ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Text(
                                        r.title ?? '',
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 13,
                                          fontWeight: selected
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: selected
                                              ? const Color(0xFF92700A)
                                              : const Color(0xFF1E2A3A),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 20),
                            ],
                            // Text field
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.grey[300]!),
                              ),
                              child: TextField(
                                maxLines: 5,
                                decoration: InputDecoration(
                                  hintText:
                                      'Write a compliment or suggestion...',
                                  hintStyle: TextStyle(
                                      color: Colors.grey[400], fontSize: 14),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.all(14),
                                ),
                                onChanged: (v) => reviewids
                                    .isNotEmpty, // keep reference alive
                                // Use a controller we build locally
                                controller: TextEditingController(),
                              ),
                            ),
                            const SizedBox(height: 100),
                          ],
                        ),
                      ),
                    ),
                    // Submit button
                    Container(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, -4),
                          ),
                        ],
                      ),
                      child: GestureDetector(
                        onTap: isSubmitting
                            ? null
                            : () async {
                                setSheetState(() => isSubmitting = true);
                                await reviewCtrl.reviewapi(
                                  uid: _userId ?? '',
                                  d_id: driverId,
                                  review: '',
                                  def_review: reviewids,
                                  tot_star: '$localRating',
                                  request_id: requestId,
                                  context: ctx,
                                );
                                setSheetState(() => isSubmitting = false);
                                if (mounted) {
                                  Navigator.pop(ctx);
                                  setState(() {
                                    _userRating = localRating;
                                    _hasRated = true;
                                  });
                                }
                              },
                        child: Container(
                          width: double.infinity,
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7C334),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.black,
                                  ),
                                )
                              : const Text(
                                  'Submit Review',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _avatarPlaceholder() => Container(
        height: 80,
        width: 80,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.person, size: 44, color: Colors.grey[400]),
      );

  Widget _buildBottomButtons() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: () => _downloadReceipt(),
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(
              'Download Receipt',
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                height: 1.02,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF1F2937),
              side: const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${months[date.month - 1]} ${date.day.toString().padLeft(2, '0')}, ${date.year}';
  }

  void _callDriver(String driverPhone) async {
    // Use the phone from API, fallback to global variable if empty
    final phone = driverPhone.isNotEmpty ? driverPhone : driverphonenumber;
    if (phone.isNotEmpty) {
      final url = Uri.parse('tel:$phone');
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Driver phone number not available'),
          backgroundColor: Colors.red.shade400,
        ),
      );
    }
  }

  void _openChat() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(),
      ),
    );
  }

  Future<void> _downloadReceipt() async {
    final invoiceUrl = _orderDetailsController.rideOrderDetails.value?.data?.invoiceUrl;

    if (invoiceUrl != null && invoiceUrl.isNotEmpty) {
      final uri = Uri.tryParse(invoiceUrl);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }

    // Fallback: generate PDF locally
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: Colors.black),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Receipt',
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                color: Colors.black,
              ),
            ),
            backgroundColor: Colors.white,
            elevation: 0,
          ),
          body: PdfPreview(
            build: (format) => makeRideCompletedPdf(),
          ),
        ),
      ),
    );
  }
}
