// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/cupertino.dart';

import 'package:flutter/services.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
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
import 'package:poolpal/app_screen/home_screen.dart';
import 'package:poolpal/app_screen/map_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/tip_controller.dart';
import 'package:poolpal/main.dart';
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

class ChooseRideScreen extends StatefulWidget {
  final double latpic;
  final double longpic;
  final double latdrop;
  final double longdrop;
  final List<PointLatLng> destinationlat;

  const ChooseRideScreen(
      {super.key,
      required this.latpic,
      required this.longpic,
      required this.latdrop,
      required this.longdrop,
      required this.destinationlat});

  @override
  State<ChooseRideScreen> createState() => _ChooseRideScreenState();
}

class _ChooseRideScreenState extends State<ChooseRideScreen> {
  List<PointLatLng> _dropOffPoints = [];

  // Socate Code

  var decodeUid;
  // late IO.Socket socket;
  var currencyy;
  bool _chooseSocketConnected = false;
  socketConnect() async {
    if (_chooseSocketConnected) return;
    try {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    var currency = preferences.getString("currenci");
    if (uid == null) return;
    decodeUid = jsonDecode(uid);
    currencyy = currency != null ? jsonDecode(currency) : "₹";

    useridgloable = decodeUid['id'];
    parcel_useridgloable = decodeUid['id'];
    print("****home screen*****:--- ($useridgloable)");
    print("*********:--- ($currencyy)");

    if (mounted) setState(() {});

    _chooseSocketConnected = true;
    socket.connect();

    _connectSocket();
    } catch (e) {
      print('[socket] Error in socketConnect: $e');
    }
  }

  @override
  void dispose() {
    // Remove only the listeners this screen registered.
    // Do NOT call socket.dispose() — socket is a global owned by MapScreen.
    // Disposing it here kills it for MapScreen and causes double-disconnect.
    socket.off('homemap');
    // acceptvehrequest listener is owned by commonbottomsheetrequestsend — do not off() it here
    socket.off('connect');
    socket.off('disconnect');
    socket.off('connect_error');
    super.dispose();
  }

  _connectSocket() async {
    if (mounted) {
      setState(() {
        // midseconde = modual_calculateController.modualCalculateApiModel!.caldriver![0].id!;
      });
    }

    // Clear stacked listeners before re-adding
    socket.off('connect');
    socket.off('disconnect');
    socket.off('connect_error');

    socket.onConnect(
        (data) => print('[socket] Connection established Connected home screen'));
    socket.onConnectError((data) => print('[socket] Connect Error home screen: $data'));
    socket.onDisconnect(
        (data) => print('[socket] Socket.IO server disconnected home screen'));

    print("*********midsecounde*********:--  ($midseconde)");
    print("*********midsecounde*********:--  ($vihicalrice)");
    vihicalCalculateController
        .vihicalcalculateApi(
            uid: useridgloable.toString(),
            mid: "$midseconde",
            pickup_lat_lon: "$latitudepick,$longitudepick",
            drop_lat_lon: "$latitudedrop,$longitudedrop",
            drop_lat_lon_list: onlypass)
        .then(
      (value) {
        print("-----------------:--- $value");
        if (value != null && value["Result"] == false) {
          final msg = value["message"] != null
              ? value["message"].toString().trim()
              : "";
          showAppToast(msg.isNotEmpty ? msg : "Address is not in the zone!");
          return;
        }
        // Check if model and caldriver are not null before accessing
        final model = vihicalCalculateController.vihicalCalculateModel;
        final caldriver = model?.caldriver;
        if (model == null || caldriver == null || caldriver.isEmpty) {
          print("No drivers available or model is null");
          return;
        }
        for (int i = 0; i < caldriver.length; i++) {
          final driver = caldriver[i];
          final lat = driver.latitude;
          final lng = driver.longitude;
          if (lat != null && lng != null) {
            vihicallocationsbiddingoff
                .add(LatLng(double.parse(lat), double.parse(lng)));
            _iconPathsbiddingoff.add(Config.fullImageUrl(driver.image ?? ''));
          }
        }
        _addMarkers();
      },
    );

    socket.on('homemap', (homemap) {
      print("++++++ // ++++ :---  $homemap");
      print("Vehicle is of type: ${homemap.runtimeType}");
      print("Vehicle keys: ${homemap.keys}");
      print("++++stutus+++:-- : ${homemap.keys}");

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
          if (value != null && value["Result"] == false) {
            final msg = value["message"] != null
                ? value["message"].toString().trim()
                : "";
            showAppToast(msg.isNotEmpty ? msg : "Address is not in the zone!");
            return;
          }
          // Check if model and caldriver are not null before accessing
          final model = vihicalCalculateController.vihicalCalculateModel;
          final caldriver = model?.caldriver;
          if (model == null || caldriver == null || caldriver.isEmpty) {
            print("No drivers available or model is null in homemap");
            return;
          }
          for (int i = 0; i < caldriver.length; i++) {
            final driver = caldriver[i];
            final lat = driver.latitude;
            final lng = driver.longitude;
            if (lat != null && lng != null) {
              vihicallocationsbiddingoff
                  .add(LatLng(double.parse(lat), double.parse(lng)));
              _iconPathsbiddingoff
                  .add(Config.fullImageUrl(driver.image ?? ''));
            }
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
    await ensureCustomerSocketConnected();
    if (!socket.connected) {
      await Future.delayed(const Duration(milliseconds: 500));
    }
    final payload = {
      'requestid': addVihicalCalculateController.addVihicalCalculateModel!.id,
      'driverid': vihicalCalculateController.vihicalCalculateModel!.driverId,
      'c_id': useridgloable,
    };
    print('[socket] emitting vehiclerequest: $payload');
    socket.emit('vehiclerequest', payload);
  }

  String themeForMap = "";

  mapThemeStyle({required context}) {
    if (darkMode == true) {
      DefaultAssetBundle.of(context)
          .loadString("assets/dark_mode_style.json")
          .then(
        (value) {
          if (mounted) {
            setState(() {
              themeForMap = value;
            });
          }
        },
      );
    }
  }

  @override
  void initState() {
    super.initState();
    // getdata();
    select = -1;
    vihicalname = "";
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
  }

  late GoogleMapController mapController;

  Map<MarkerId, Marker> markers = {};
  // Set<Marker> markers = {};
  // Set<Marker> markers = Set();
  Map<PolylineId, Polyline> polylines = {};
  List<LatLng> polylineCoordinates = [];
  PolylinePoints polylinePoints = PolylinePoints();

  bool infoWindowShown = false; // flag

  void _onMapCreated(GoogleMapController controller) async {
    mapController = controller;

    await Future.delayed(Duration(milliseconds: 500));

    if (!mounted) return;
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
      // Collect all points to show
      final points = <LatLng>[
        LatLng(widget.latpic, widget.longpic),
        LatLng(widget.latdrop, widget.longdrop),
        ..._dropOffPoints.map((e) => LatLng(e.latitude, e.longitude)),
        ...vihicallocationsbiddingoff,
      ];

      if (points.isEmpty) return;

      if (points.length == 1) {
        await mapController.animateCamera(
          CameraUpdate.newLatLngZoom(points.first, 16.0),
        );
        return;
      }

      // Calculate bounds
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

      // Ensure non-zero bounds (when pickup and drop are same/close)
      const double minDelta = 0.002;
      if (maxLat - minLat < minDelta) {
        minLat -= minDelta / 2;
        maxLat += minDelta / 2;
      }
      if (maxLng - minLng < minDelta) {
        minLng -= minDelta / 2;
        maxLng += minDelta / 2;
      }

      final bounds = LatLngBounds(
        southwest: LatLng(minLat, minLng),
        northeast: LatLng(maxLat, maxLng),
      );

      // Fit bounds with padding so both pickup and drop markers are visible
      const double boundsPadding = 80.0;
      await mapController.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, boundsPadding),
      );

      // Wait briefly
      await Future.delayed(Duration(milliseconds: 100));

      // Now manually shift up using scrollBy
      // Positive Y values shift UP
      await mapController.animateCamera(
        CameraUpdate.scrollBy(0, 180), // Adjust this value (start with 180)
      );

      // Wait for camera to settle
      await Future.delayed(Duration(milliseconds: 300));
    } catch (e) {
      print("Error zooming to markers: $e");
      // Use the simpler fallback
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
      await mapController.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(centerLat, centerLng), zoomLevel),
      );

      // Wait for zoom to complete
      await Future.delayed(Duration(milliseconds: 300));

      // NOW shift UP for bottom card
      // Positive Y = shift UP, Negative Y = shift DOWN
      // Start with 150px shift, adjust as needed
      await mapController.animateCamera(
        CameraUpdate.scrollBy(0, 150),
      );

      // Wait for shift to complete
      await Future.delayed(Duration(milliseconds: 200));

      // Optional: If you have vehicle markers, you might need to zoom out a bit more
      if (vihicallocationsbiddingoff.isNotEmpty) {
        await Future.delayed(Duration(milliseconds: 100));
        await mapController.animateCamera(
          CameraUpdate.scrollBy(0, 30), // Extra shift if needed
        );
      }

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
    await mapController.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(centerLat, centerLng), 14.0),
    );

    // Wait
    await Future.delayed(Duration(milliseconds: 400));

    // Shift up based on screen height
    // For ~440px bottom card, shift up ~1/3 of the card height
    final shiftAmount = screenHeight * 0.15; // ~150px on most devices

    await mapController.animateCamera(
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
      await mapController.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(centerLat, centerLng), zoomLevel),
      );

      // Wait then shift view up for bottom card
      await Future.delayed(Duration(milliseconds: 300));

      // Shift up by ~100 pixels (adjust based on your bottom card height)
      await mapController.animateCamera(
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

  _addMarker(LatLng position, String id, BitmapDescriptor descriptor) async {
    print("=== _addMarker (PICKUP) called ===");
    print("Position: $position, ID: $id");
    print("Loading icon: assets/pickup.png");
    BitmapDescriptor icon;
    try {
      final markIcon = await getImages("assets/pickup.png", 80);
      icon = BitmapDescriptor.fromBytes(markIcon);
      print("PICKUP marker icon loaded successfully");
    } catch (e) {
      print("PICKUP marker icon failed to load: $e");
      icon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
    }
    MarkerId markerId = MarkerId(id);

    // Visible "edit" affordance in title
    final titleText =
        "✎ ${picktitle == "" ? "${pickupcontroller.text} ..." : picktitle}";

    Marker marker = Marker(
      markerId: markerId,
      icon: icon,
      position: position,
      infoWindow: InfoWindow(
        title: titleText,
        snippet: picksubtitle,
        onTap: () {
          _navigateToEditScreen(
            isPickup: true,
            currentPosition: position,
            currentTitle:
                "${picktitle == "" ? "${pickupcontroller.text}" : picktitle}",
            currentSubtitle: picksubtitle,
          );
        },
      ),
      onTap: () {
        // Show info window when marker is tapped
        mapController.showMarkerInfoWindow(markerId);
      },
    );

    // Add marker and update UI
    markers[markerId] = marker;
    if (mounted) setState(() {});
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
    print("=== _addMarker2 (DROP/DESTINATION) called ===");
    print("Position: $position, ID: $id");
    print("Loading icon: assets/drop.png");
    BitmapDescriptor icon;
    try {
      final markIcon = await getImages("assets/drop.png", 80);
      icon = BitmapDescriptor.fromBytes(markIcon);
      print("DROP marker icon loaded successfully");
    } catch (e) {
      print("DROP marker icon failed to load: $e");
      icon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
    }
    MarkerId markerId = MarkerId(id);
    Marker marker = Marker(
      markerId: markerId,
      icon: icon,
      position: position,
      infoWindow: InfoWindow(
        title: droptitle.isEmpty ? dropcontroller.text : droptitle,
        snippet: dropsubtitle,
        onTap: () {
          _navigateToEditScreen(
            isPickup: false,
            currentPosition: position,
            currentTitle: droptitle,
            currentSubtitle: dropsubtitle,
          );
        },
      ),
      onTap: () {
        // Show info window when marker is tapped
        mapController.showMarkerInfoWindow(markerId);
      },
    );
    markers[markerId] = marker;
    if (mounted) setState(() {});
  }

  _addMarker3(String id) async {
    print("=== _addMarker3 (ADDITIONAL DROP POINTS) called ===");
    print("Drop off points count: ${_dropOffPoints.length}");
    for (int a = 0; a < _dropOffPoints.length; a++) {
      print("Loading drop point $a icon: assets/drop.png");
      final Uint8List markIcon = await getImages("assets/drop.png", 80);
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
          mapController.showMarkerInfoWindow(markerId);
        },
      );

      markers[markerId] = marker;
    }
  }

  addPolyLine(List<LatLng> polylineCoordinates) {
    PolylineId id = const PolylineId("poly");
    Polyline polyline = Polyline(
      polylineId: id,
      color: theamcolor,
      // points: [...polylineCoordinates,..._dropOffPoints],
      points: polylineCoordinates,
      width: 3,
    );
    polylines[id] = polyline;
    if (mounted) setState(() {});
  }

  Future getDirections(
      {required PointLatLng lat1,
      required PointLatLng lat2,
      required List<PointLatLng> dropOffPoints}) async {
    List<LatLng> polylineCoordinates = [];
    List<PointLatLng> allPoints = [lat1, lat2, ...dropOffPoints];

    for (int i = 0; i < allPoints.length - 1; i++) {
      PointLatLng point1 = allPoints[i];
      PointLatLng point2 = allPoints[i + 1];

      PolylineResult result = await polylinePoints.getRouteBetweenCoordinates(request: PolylineRequest(origin: point1, destination: point2, mode: TravelMode.driving), googleApiKey: Config.mapkey);

      if (result.points.isNotEmpty) {
        for (var point in result.points) {
          polylineCoordinates.add(LatLng(point.latitude, point.longitude));
        }
      } else {
        // Handle the case where no route is found
      }
    }

    addPolyLine(polylineCoordinates);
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
              targetWidth: 30, targetHeight: 50);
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

    // Check if widget is still mounted before calling setState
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

      for (var i = 0; i < vihicallocationsbiddingoff.length; i++) {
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
        bottomNavigationBar: GetBuilder<Modual_CalculateController>(
            builder: (modual_calculateController) {
          return modual_calculateController.isLoading
              ? const Center(child: PleaseWaitWidget(textColor: Colors.black87))
              : Stack(
                  alignment: Alignment.bottomCenter,
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      // alignment: Alignment.bottomCenter,
                      height: screenHeight * .4,
                      width: Get.width,
                      decoration: BoxDecoration(
                        color: notifier.containercolore,
                        borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(20),
                            topRight: Radius.circular(20)),
                      ),
                      child: SafeArea(
                        top: false,
                        child: SingleChildScrollView(
                          child: Column(
                            children: const [
                              SizedBox(
                                height: 10,
                              ),
                              // if (modual_calculateController
                              //             .couriermodualCalculateApiModel !=
                              //         null &&
                              //     modual_calculateController
                              //         .couriermodualCalculateApiModel!
                              //         .caldriver!
                              //         .isNotEmpty)
                              //   InkWell(
                              //     onTap: () {
                              //       setState(() {
                              //         select = -2;

                              //         vihicalname = "Courier";
                              //         vihicalimage = "assets/images/courier.png";
                              //         parcelVehicle_id =
                              //             modual_calculateController
                              //                 .couriermodualCalculateApiModel!
                              //                 .caldriver![0]
                              //                 .id!
                              //                 .toString();
                              //         parcelPrice = double.tryParse(
                              //                 modual_calculateController
                              //                     .couriermodualCalculateApiModel!
                              //                     .caldriver![0]
                              //                     .finalPrice
                              //                     .toString()) ??
                              //             0.0;
                              //         parcelMidseconde =
                              //             modual_calculateController
                              //                 .couriermodualCalculateApiModel!
                              //                 .caldriver![0]
                              //                 .id!;

                              //         parcelTotalkm = double.parse(
                              //             modual_calculateController
                              //                 .couriermodualCalculateApiModel!
                              //                 .caldriver![0]
                              //                 .dropKm!
                              //                 .toString());
                              //         parcelTot_time = modual_calculateController
                              //             .couriermodualCalculateApiModel!
                              //             .caldriver![0]
                              //             .dropTime!
                              //             .toString();
                              //         parcelTot_hour = modual_calculateController
                              //             .couriermodualCalculateApiModel!
                              //             .caldriver![0]
                              //             .dropHour!
                              //             .toString();
                              //       });

                              //       parcelCalculateApiController
                              //           .vihicalcalculateApi(
                              //               uid: parcel_useridgloable.toString(),
                              //               mid: parcelMidseconde.toString(),
                              //               weight: weight,
                              //               pickup_lat_lon:
                              //                   "$latitudepick,$longitudepick",
                              //               drop_lat_lon:
                              //                   "$latitudedrop,$longitudedrop",
                              //               drop_lat_lon_list: onlypass)
                              //           .then(
                              //         (value) {
                              //           setState(() {});

                              //           if (value["Result"] == true) {
                              //             for (int i = 0;
                              //                 i <
                              //                     parcelCalculateApiController
                              //                         .parcelCalculateModel!
                              //                         .calDriver!
                              //                         .length;
                              //                 i++) {
                              //               // print("+++parcelCalculateApiController.parcelCalculateModel!.caldriver!.length+++:-- ${parcelCalculateApiController.parcelCalculateModel!.caldriver!.length}");
                              //               vihicallocationsbiddingoff.add(LatLng(
                              //                   double.parse(
                              //                       parcelCalculateApiController
                              //                           .parcelCalculateModel!
                              //                           .calDriver![i]
                              //                           .latitude!),
                              //                   double.parse(
                              //                       parcelCalculateApiController
                              //                           .parcelCalculateModel!
                              //                           .calDriver![i]
                              //                           .longitude!)));
                              //               _iconPathsbiddingoff.add(
                              //                   "${Config.imageurl}${parcelCalculateApiController.parcelCalculateModel!.calDriver![i].image}");
                              //             }
                              //             _addMarkers();
                              //           } else {
                              //             markers.clear();
                              //             _addMarker(
                              //                 LatLng(
                              //                     widget.latpic, widget.longpic),
                              //                 "origin",
                              //                 BitmapDescriptor.defaultMarker);

                              //             /// destination marker
                              //             _addMarker2(
                              //                 LatLng(widget.latdrop,
                              //                     widget.longdrop),
                              //                 "destination",
                              //                 BitmapDescriptor
                              //                     .defaultMarkerWithHue(90));

                              //             for (int a = 0;
                              //                 a < _dropOffPoints.length;
                              //                 a++) {
                              //               _addMarker3("destination");
                              //             }

                              //             getDirections(
                              //                 lat1: PointLatLng(
                              //                     widget.latpic, widget.longpic),
                              //                 lat2: PointLatLng(widget.latdrop,
                              //                     widget.longdrop),
                              //                 dropOffPoints: _dropOffPoints);
                              //           }
                              //         },
                              //       );
                              //     },
                              //     child: _courierBoxUI(
                              //         select == -2,
                              //         notifier,
                              //         theamcolor,
                              //         double.tryParse(modual_calculateController
                              //                 .couriermodualCalculateApiModel!
                              //                 .caldriver![0]
                              //                 .finalPrice
                              //                 .toString()) ??
                              //             0.0,
                              //         modual_calculateController
                              //             .couriermodualCalculateApiModel!
                              //             .caldriver![0]
                              //             .dropTime!
                              //             .toString()),
                              //   ),
                              // const SizedBox(
                              //   height: 10,
                              // ),
                              // Padding(
                              //   padding:
                              //       const EdgeInsets.symmetric(horizontal: 16),
                              //   child: ListView.separated(
                              //       separatorBuilder: (context, index) {
                              //         return const SizedBox(height: 8);
                              //       },
                              //       shrinkWrap: true,
                              //       scrollDirection: Axis.vertical,
                              //       // physics: BouncingScrollPhysics(),
                              //       physics: const NeverScrollableScrollPhysics(),
                              //       itemCount: modual_calculateController
                              //           .modualCalculateApiModel!
                              //           .caldriver!
                              //           .length,
                              //       itemBuilder:
                              //           (BuildContext context, int index) {
                              //         // --------------------------------
                              //         final realIndex =
                              //             index; // shift index for real data
                              //         // final driver = modual_calculateController
                              //         //     .modualCalculateApiModel!
                              //         //     .caldriver![realIndex];
                              //         return InkWell(
                              //           onTap: () {
                              //             setState(() {
                              //               select = realIndex;
                              //               // markers.clear();
                              //               vihicallocationsbiddingoff.clear();
                              //               _iconPathsbiddingoff.clear();
                              //               print(
                              //                   "++++vihicallocationsbiddingoff+++++:-- $vihicallocationsbiddingoff");
                              //               print(
                              //                   "+++++_iconPathsbiddingoff++++++++++:-- $_iconPathsbiddingoff");
                              //               setState(() {});

                              //               midseconde =
                              //                   modual_calculateController
                              //                       .modualCalculateApiModel!
                              //                       .caldriver![realIndex]
                              //                       .id!;
                              //               vihicalrice = double.parse(
                              //                   modual_calculateController
                              //                       .modualCalculateApiModel!
                              //                       .caldriver![realIndex]
                              //                       .finalPrice!
                              //                       .toString());
                              //               totalkm = double.parse(
                              //                   modual_calculateController
                              //                       .modualCalculateApiModel!
                              //                       .caldriver![realIndex]
                              //                       .dropKm!
                              //                       .toString());
                              //               tot_time = modual_calculateController
                              //                   .modualCalculateApiModel!
                              //                   .caldriver![realIndex]
                              //                   .dropTime!
                              //                   .toString();
                              //               tot_hour = modual_calculateController
                              //                   .modualCalculateApiModel!
                              //                   .caldriver![realIndex]
                              //                   .dropHour!
                              //                   .toString();
                              //               tot_secound = "0";

                              //               setState(() {
                              //                 vihicalname =
                              //                     modual_calculateController
                              //                         .modualCalculateApiModel!
                              //                         .caldriver![realIndex]
                              //                         .name!
                              //                         .toString();
                              //                 vihicalimage =
                              //                     modual_calculateController
                              //                         .modualCalculateApiModel!
                              //                         .caldriver![realIndex]
                              //                         .image!
                              //                         .toString();
                              //                 vehicle_id =
                              //                     modual_calculateController
                              //                         .modualCalculateApiModel!
                              //                         .caldriver![realIndex]
                              //                         .id!
                              //                         .toString();
                              //               });
                              //               print(
                              //                   "+++++dropprice++++++++++:-- $vihicalrice");

                              //               vihicalCalculateController
                              //                   .vihicalcalculateApi(
                              //                       uid: useridgloable.toString(),
                              //                       mid: midseconde.toString(),
                              //                       pickup_lat_lon:
                              //                           "$latitudepick,$longitudepick",
                              //                       drop_lat_lon:
                              //                           "$latitudedrop,$longitudedrop",
                              //                       drop_lat_lon_list: onlypass)
                              //                   .then(
                              //                 (value) {
                              //                   setState(() {});

                              //                   if (value["Result"] == true) {
                              //                     for (int i = 0;
                              //                         i <
                              //                             vihicalCalculateController
                              //                                 .vihicalCalculateModel!
                              //                                 .caldriver!
                              //                                 .length;
                              //                         i++) {
                              //                       // print("+++vihicalCalculateController.vihicalCalculateModel!.caldriver!.length+++:-- ${vihicalCalculateController.vihicalCalculateModel!.caldriver!.length}");
                              //                       vihicallocationsbiddingoff.add(LatLng(
                              //                           double.parse(
                              //                               vihicalCalculateController
                              //                                   .vihicalCalculateModel!
                              //                                   .caldriver![i]
                              //                                   .latitude!),
                              //                           double.parse(
                              //                               vihicalCalculateController
                              //                                   .vihicalCalculateModel!
                              //                                   .caldriver![i]
                              //                                   .longitude!)));
                              //                       _iconPathsbiddingoff.add(
                              //                           "${Config.imageurl}${vihicalCalculateController.vihicalCalculateModel!.caldriver![i].image}");
                              //                     }
                              //                     _addMarkers();
                              //                   } else {
                              //                     markers.clear();
                              //                     _addMarker(
                              //                         LatLng(widget.latpic,
                              //                             widget.longpic),
                              //                         "origin",
                              //                         BitmapDescriptor
                              //                             .defaultMarker);

                              //                     /// destination marker
                              //                     _addMarker2(
                              //                         LatLng(widget.latdrop,
                              //                             widget.longdrop),
                              //                         "destination",
                              //                         BitmapDescriptor
                              //                             .defaultMarkerWithHue(
                              //                                 90));

                              //                     for (int a = 0;
                              //                         a < _dropOffPoints.length;
                              //                         a++) {
                              //                       _addMarker3("destination");
                              //                     }

                              //                     getDirections(
                              //                         lat1: PointLatLng(
                              //                             widget.latpic,
                              //                             widget.longpic),
                              //                         lat2: PointLatLng(
                              //                             widget.latdrop,
                              //                             widget.longdrop),
                              //                         dropOffPoints:
                              //                             _dropOffPoints);
                              //                   }
                              //                 },
                              //               );
                              //               // print("+++midseconde+++:-- ${midseconde}");
                              //             });
                              //           },
                              //           child: Container(
                              //             width: Get.width,
                              //             margin:
                              //                 const EdgeInsets.only(bottom: 6),
                              //             decoration: BoxDecoration(
                              //               color: select == realIndex
                              //                   ? theamcolor.withOpacity(0.06)
                              //                   : notifier.containercolore,
                              //               border: Border.all(
                              //                   color: select == realIndex
                              //                       ? theamcolor
                              //                       : Colors.grey.shade200,
                              //                   width:
                              //                       select == realIndex ? 2 : 1),
                              //               borderRadius:
                              //                   BorderRadius.circular(14),
                              //               boxShadow: select == realIndex
                              //                   ? [
                              //                       BoxShadow(
                              //                         color: theamcolor
                              //                             .withOpacity(0.12),
                              //                         spreadRadius: 0,
                              //                         blurRadius: 10,
                              //                         offset: const Offset(0, 3),
                              //                       ),
                              //                     ]
                              //                   : [
                              //                       BoxShadow(
                              //                         color: Colors.black
                              //                             .withOpacity(0.03),
                              //                         spreadRadius: 0,
                              //                         blurRadius: 4,
                              //                         offset: const Offset(0, 1),
                              //                       ),
                              //                     ],
                              //             ),
                              //             child: Padding(
                              //               padding: const EdgeInsets.all(12.0),
                              //               child: Row(
                              //                 children: [
                              //                   // Vehicle image
                              //                   Container(
                              //                     height: 50,
                              //                     width: 50,
                              //                     decoration: BoxDecoration(
                              //                       color: select == realIndex
                              //                           ? Colors.white
                              //                           : Colors.grey.shade50,
                              //                       shape: BoxShape.circle,
                              //                       border: Border.all(
                              //                         color: select == realIndex
                              //                             ? theamcolor
                              //                                 .withOpacity(0.3)
                              //                             : Colors.grey.shade200,
                              //                         width: 2,
                              //                       ),
                              //                     ),
                              //                     child: ClipOval(
                              //                       child: Padding(
                              //                         padding:
                              //                             const EdgeInsets.all(
                              //                                 6.0),
                              //                         child: Image.network(
                              //                           "${Config.imageurl}${modual_calculateController.modualCalculateApiModel!.caldriver![realIndex].image}",
                              //                           fit: BoxFit.contain,
                              //                           errorBuilder: (context,
                              //                               error, stackTrace) {
                              //                             return Image.asset(
                              //                               'assets/images/Motorcycle.png',
                              //                               fit: BoxFit.contain,
                              //                             );
                              //                           },
                              //                         ),
                              //                       ),
                              //                     ),
                              //                   ),
                              //                   const SizedBox(width: 12),
                              //                   // Vehicle details
                              //                   Expanded(
                              //                     child: Column(
                              //                       crossAxisAlignment:
                              //                           CrossAxisAlignment.start,
                              //                       mainAxisSize:
                              //                           MainAxisSize.min,
                              //                       children: [
                              //                         Row(
                              //                           children: [
                              //                             Expanded(
                              //                               child: Text(
                              //                                 '${modual_calculateController.modualCalculateApiModel!.caldriver![realIndex].name}',
                              //                                 style: GoogleFonts
                              //                                     .roboto(
                              //                                   color: notifier
                              //                                       .textColor,
                              //                                   fontSize: 16,
                              //                                   fontWeight:
                              //                                       FontWeight
                              //                                           .w700,
                              //                                   letterSpacing:
                              //                                       -0.2,
                              //                                 ),
                              //                                 maxLines: 1,
                              //                                 overflow:
                              //                                     TextOverflow
                              //                                         .ellipsis,
                              //                               ),
                              //                             ),
                              //                             // Arrival time
                              //                             Container(
                              //                               padding:
                              //                                   const EdgeInsets
                              //                                       .symmetric(
                              //                                       horizontal: 6,
                              //                                       vertical: 3),
                              //                               decoration:
                              //                                   BoxDecoration(
                              //                                 color: Colors
                              //                                     .green.shade50,
                              //                                 borderRadius:
                              //                                     BorderRadius
                              //                                         .circular(
                              //                                             12),
                              //                               ),
                              //                               child: Row(
                              //                                 mainAxisSize:
                              //                                     MainAxisSize
                              //                                         .min,
                              //                                 children: [
                              //                                   Icon(
                              //                                     Icons
                              //                                         .access_time_rounded,
                              //                                     color: Colors
                              //                                         .green
                              //                                         .shade700,
                              //                                     size: 11,
                              //                                   ),
                              //                                   const SizedBox(
                              //                                       width: 3),
                              //                                   Text(
                              //                                     '${modual_calculateController.modualCalculateApiModel!.caldriver![realIndex].driPicTime}m',
                              //                                     style:
                              //                                         GoogleFonts
                              //                                             .roboto(
                              //                                       color: Colors
                              //                                           .green
                              //                                           .shade700,
                              //                                       fontSize: 10,
                              //                                       fontWeight:
                              //                                           FontWeight
                              //                                               .w600,
                              //                                     ),
                              //                                   ),
                              //                                 ],
                              //                               ),
                              //                             ),
                              //                           ],
                              //                         ),
                              //                         const SizedBox(height: 4),
                              //                         Row(
                              //                           children: [
                              //                             if (select == index)
                              //                               Container(
                              //                                 margin:
                              //                                     const EdgeInsets
                              //                                         .only(
                              //                                         right: 6),
                              //                                 padding:
                              //                                     const EdgeInsets
                              //                                         .symmetric(
                              //                                         horizontal:
                              //                                             6,
                              //                                         vertical:
                              //                                             2),
                              //                                 decoration:
                              //                                     BoxDecoration(
                              //                                   color: theamcolor
                              //                                       .withOpacity(
                              //                                           0.1),
                              //                                   borderRadius:
                              //                                       BorderRadius
                              //                                           .circular(
                              //                                               6),
                              //                                 ),
                              //                                 child: Row(
                              //                                   mainAxisSize:
                              //                                       MainAxisSize
                              //                                           .min,
                              //                                   children: [
                              //                                     Icon(
                              //                                       Icons
                              //                                           .person_outline_rounded,
                              //                                       size: 11,
                              //                                       color:
                              //                                           theamcolor,
                              //                                     ),
                              //                                     const SizedBox(
                              //                                         width: 3),
                              //                                     Text(
                              //                                       "${modual_calculateController.modualCalculateApiModel!.caldriver![realIndex].passengerCapacity ?? 0}",
                              //                                       style:
                              //                                           GoogleFonts
                              //                                               .roboto(
                              //                                         color:
                              //                                             theamcolor,
                              //                                         fontSize:
                              //                                             10,
                              //                                         fontWeight:
                              //                                             FontWeight
                              //                                                 .w600,
                              //                                       ),
                              //                                     ),
                              //                                   ],
                              //                                 ),
                              //                               ),
                              //                             Expanded(
                              //                               child: Text(
                              //                                 'Drop ${modual_calculateController.modualCalculateApiModel!.caldriver![realIndex].driPicDrop}',
                              //                                 style: GoogleFonts
                              //                                     .roboto(
                              //                                   color: Colors.grey
                              //                                       .shade600,
                              //                                   fontSize: 11,
                              //                                   fontWeight:
                              //                                       FontWeight
                              //                                           .w400,
                              //                                 ),
                              //                                 maxLines: 1,
                              //                                 overflow:
                              //                                     TextOverflow
                              //                                         .ellipsis,
                              //                               ),
                              //                             ),
                              //                           ],
                              //                         ),
                              //                       ],
                              //                     ),
                              //                   ),
                              //                   const SizedBox(width: 8),
                              //                   // Price
                              //                   Column(
                              //                     mainAxisAlignment:
                              //                         MainAxisAlignment.center,
                              //                     crossAxisAlignment:
                              //                         CrossAxisAlignment.end,
                              //                     mainAxisSize: MainAxisSize.min,
                              //                     children: [
                              //                       Text(
                              //                         "$currencyy${modual_calculateController.modualCalculateApiModel!.caldriver![realIndex].finalPrice ?? 0}",
                              //                         style: TextStyle(
                              //                           fontFamily:
                              //                               AppFonts.fontFamily,
                              //                           color: select == index
                              //                               ? theamcolor
                              //                               : notifier.textColor,
                              //                           fontSize: 17,
                              //                           fontWeight:
                              //                               FontWeight.w800,
                              //                           letterSpacing: -0.3,
                              //                         ),
                              //                       ),
                              //                       if (select == index)
                              //                         Container(
                              //                           margin:
                              //                               const EdgeInsets.only(
                              //                                   top: 3),
                              //                           padding: const EdgeInsets
                              //                               .symmetric(
                              //                               horizontal: 6,
                              //                               vertical: 2),
                              //                           decoration: BoxDecoration(
                              //                             color: Colors
                              //                                 .green.shade500,
                              //                             borderRadius:
                              //                                 BorderRadius
                              //                                     .circular(5),
                              //                           ),
                              //                           child: Text(
                              //                             'Selected',
                              //                             style: TextStyle(
                              //                               fontFamily: AppFonts
                              //                                   .fontFamily,
                              //                               color: Colors.white,
                              //                               fontSize: 9,
                              //                               fontWeight:
                              //                                   FontWeight.w600,
                              //                             ),
                              //                           ),
                              //                         ),
                              //                     ],
                              //                   ),
                              //                 ],
                              //               ),
                              //             ),
                              //           ),
                              //         );
                              //       }),
                              // ),

                              const SizedBox(
                                height: 130,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: screenHeight * .35,
                      child: SafeArea(
                        top: false,
                        child: Column(
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    "Confirm Location",
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                      height: 1.02,
                                      letterSpacing: -0.55,
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => Navigator.pop(context),
                                    borderRadius: BorderRadius.circular(20),
                                    child: Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: ImageIcon(
                                        const AssetImage(
                                            'assets/images/edit_icon.png'),
                                        size: 17,
                                        color: theamcolor,
                                      ),
                                    ),
                                  )
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 10),
                              child: Card(
                                elevation: 3,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      /// Title

                                      const SizedBox(height: 14),

                                      /// Pickup
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            // margin: const EdgeInsets.only(top: 6),
                                            width: 5,
                                            height: 12,
                                            decoration: BoxDecoration(
                                                color: Colors.black,
                                                borderRadius:
                                                    BorderRadius.circular(5)),
                                          ),
                                          const SizedBox(width: 10),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                "Pickup",
                                                style: TextStyle(
                                                  fontFamily:
                                                      AppFonts.fontFamily,
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                  fontWeight: FontWeight.w500,
                                                  height: 1.02,
                                                  letterSpacing: -0.55,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              SizedBox(
                                                width: context.width - 80,
                                                child: Text(
                                                  picktitle.isNotEmpty
                                                      ? picktitle
                                                      : (picksubtitle.isNotEmpty
                                                          ? picksubtitle
                                                          : pickupcontroller
                                                              .text),
                                                  style: TextStyle(
                                                    fontFamily:
                                                        AppFonts.fontFamily,
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w500,
                                                    height: 1.02,
                                                    letterSpacing: -0.55,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),

                                      const SizedBox(height: 24),

                                      /// Dropoff
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            // margin: const EdgeInsets.only(top: 6),
                                            width: 5,
                                            height: 12,
                                            decoration: BoxDecoration(
                                                color: theamcolor,
                                                borderRadius:
                                                    BorderRadius.circular(5)),
                                          ),
                                          const SizedBox(width: 10),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                "Dropoff",
                                                style: TextStyle(
                                                  fontFamily:
                                                      AppFonts.fontFamily,
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                  fontWeight: FontWeight.w500,
                                                  height: 1.02,
                                                  letterSpacing: -0.55,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              SizedBox(
                                                width: context.width - 80,
                                                child: Text(
                                                  droptitle.isNotEmpty
                                                      ? droptitle
                                                      : (dropsubtitle.isNotEmpty
                                                          ? dropsubtitle
                                                          : dropcontroller
                                                              .text),
                                                  style: TextStyle(
                                                    fontFamily:
                                                        AppFonts.fontFamily,
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w500,
                                                    height: 1.02,
                                                    letterSpacing: -0.55,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),

                                      const SizedBox(height: 20),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            /// Button
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 10),
                              child: SizedBox(
                                width: double.infinity,
                                height: 56,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFF1C232),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    elevation: 0,
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (context) => HomeScreen(
                                                latpic: widget.latpic,
                                                longpic: widget.longpic,
                                                latdrop: widget.latdrop,
                                                longdrop: widget.longdrop,
                                                destinationlat:
                                                    destinationlat)));
                                  },
                                  child: Text(
                                    "Choose Ride",
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black,
                                      height: 1.02,
                                      letterSpacing: -0.55,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    // Container(
                    //   height: 140,
                    //   decoration: BoxDecoration(
                    //     color: notifier.containercolore,
                    //     // border: Border.all(color: Colors.grey.withOpacity(0.4))
                    //     // boxShadow: [
                    //     //   BoxShadow(
                    //     //       color: Colors.grey,
                    //     //       offset: Offset(0, -0.4),
                    //     //       blurRadius: 5),
                    //     // ]
                    //   ),
                    //   child: Padding(
                    //     padding: const EdgeInsets.only(left: 10, right: 10),
                    //     child: Column(
                    //       children: [
                    //         Padding(
                    //           padding: const EdgeInsets.symmetric(
                    //               horizontal: 16.0, vertical: 16),
                    //           child: Row(
                    //             children: [
                    //               StatefulBuilder(builder: (context, setState) {
                    //                 return Expanded(
                    //                   child: _buildActionButton(
                    //                     context,
                    //                     label: couponname == ""
                    //                         ? "Coupon"
                    //                         : "$couponname",
                    //                     iconPath:
                    //                         'assets/images/SealPercent.png',
                    //                     onTap: () {
                    //                       setState(() {
                    //                         mainamount = vihicalrice.toString();
                    //                         if (couponadd.isEmpty) {
                    //                           for (int i = 0;
                    //                               i <
                    //                                   paymentGetApiController
                    //                                       .paymentgetwayapi!
                    //                                       .couponList!
                    //                                       .length;
                    //                               i++) {
                    //                             couponadd.add(false);
                    //                           }
                    //                         }
                    //                       });
                    //                       showModalBottomSheet(
                    //                         isScrollControlled: true,
                    //                         shape: const RoundedRectangleBorder(
                    //                           borderRadius: BorderRadius.only(
                    //                             topLeft: Radius.circular(30),
                    //                             topRight: Radius.circular(30),
                    //                           ),
                    //                         ),
                    //                         context: context,
                    //                         builder: (BuildContext context) {
                    //                           return StatefulBuilder(
                    //                             builder: (context, setState) {
                    //                               TextEditingController
                    //                                   couponController =
                    //                                   TextEditingController();
                    //                               TextEditingController
                    //                                   searchController =
                    //                                   TextEditingController();

                    //                               List<CouponList> couponList =
                    //                                   paymentGetApiController
                    //                                       .paymentgetwayapi!
                    //                                       .couponList!;
                    //                               List<CouponList>
                    //                                   filteredCoupons =
                    //                                   List.from(couponList);

                    //                               void filterCoupons(
                    //                                   String query) {
                    //                                 setState(() {
                    //                                   if (query.isEmpty) {
                    //                                     filteredCoupons =
                    //                                         List.from(
                    //                                             couponList);
                    //                                   } else {
                    //                                     filteredCoupons = couponList
                    //                                         .where((coupon) =>
                    //                                             (coupon.title ??
                    //                                                     "")
                    //                                                 .toLowerCase()
                    //                                                 .contains(query
                    //                                                     .toLowerCase()) ||
                    //                                             (coupon.code ??
                    //                                                     "")
                    //                                                 .toLowerCase()
                    //                                                 .contains(query
                    //                                                     .toLowerCase()))
                    //                                         .toList();
                    //                                   }
                    //                                 });
                    //                               }

                    //                               return FractionallySizedBox(
                    //                                 heightFactor:
                    //                                     0.8, // 👈 80% height
                    //                                 child: ClipRRect(
                    //                                   borderRadius:
                    //                                       const BorderRadius
                    //                                           .only(
                    //                                     topLeft:
                    //                                         Radius.circular(30),
                    //                                     topRight:
                    //                                         Radius.circular(30),
                    //                                   ),
                    //                                   child: Scaffold(
                    //                                     backgroundColor: notifier
                    //                                         .containercolore,
                    //                                     body: Padding(
                    //                                       padding:
                    //                                           const EdgeInsets
                    //                                               .all(15),
                    //                                       child: Column(
                    //                                         crossAxisAlignment:
                    //                                             CrossAxisAlignment
                    //                                                 .start,
                    //                                         children: [
                    //                                           // Title
                    //                                           Text(
                    //                                             'Apply Coupons',
                    //                                             style:
                    //                                                 GoogleFonts
                    //                                                     .roboto(
                    //                                               fontSize:
                    //                                                   20.0,
                    //                                               fontWeight:
                    //                                                   FontWeight
                    //                                                       .bold,
                    //                                               color: Colors
                    //                                                   .black,
                    //                                             ),
                    //                                           ),
                    //                                           const SizedBox(
                    //                                               height: 25.0),

                    //                                           // Coupon input with Apply button
                    //                                           TextField(
                    //                                             controller:
                    //                                                 couponController,
                    //                                             decoration:
                    //                                                 InputDecoration(
                    //                                               hintText:
                    //                                                   'Enter Coupons code',
                    //                                               hintStyle: TextStyle(
                    //                                                   fontFamily:
                    //                                                       AppFonts
                    //                                                           .fontFamily,
                    //                                                   color: Colors
                    //                                                           .grey[
                    //                                                       500]),
                    //                                               border:
                    //                                                   OutlineInputBorder(
                    //                                                 borderRadius:
                    //                                                     BorderRadius.circular(
                    //                                                         10.0),
                    //                                               ),
                    //                                               focusedBorder:
                    //                                                   OutlineInputBorder(
                    //                                                 borderRadius:
                    //                                                     BorderRadius.circular(
                    //                                                         10.0),
                    //                                                 borderSide: BorderSide(
                    //                                                     color: Colors
                    //                                                         .blue
                    //                                                         .shade700,
                    //                                                     width:
                    //                                                         2.0),
                    //                                               ),
                    //                                               contentPadding: const EdgeInsets
                    //                                                   .symmetric(
                    //                                                   vertical:
                    //                                                       14.0,
                    //                                                   horizontal:
                    //                                                       16.0),
                    //                                               suffixIcon:
                    //                                                   Padding(
                    //                                                 padding: const EdgeInsets
                    //                                                     .only(
                    //                                                     right:
                    //                                                         8.0),
                    //                                                 child:
                    //                                                     TextButton(
                    //                                                   onPressed:
                    //                                                       () {
                    //                                                     final coupon = paymentGetApiController
                    //                                                         .paymentgetwayapi!
                    //                                                         .couponList!
                    //                                                         .firstWhereOrNull(
                    //                                                       (c) =>
                    //                                                           c.code?.toLowerCase() ==
                    //                                                           couponController.text.toLowerCase(),
                    //                                                     );

                    //                                                     if (coupon !=
                    //                                                         null) {
                    //                                                       if (vihicalrice >=
                    //                                                           double.parse(coupon.minAmount.toString())) {
                    //                                                         setState(() {
                    //                                                           couponAmt = int.parse(coupon.discountAmount.toString());
                    //                                                           couponname = coupon.title ?? "";
                    //                                                           couponId = coupon.id.toString();

                    //                                                           // ✅ reset then highlight correct coupon
                    //                                                           for (int i = 0; i < couponadd.length; i++) {
                    //                                                             couponadd[i] = false;
                    //                                                           }
                    //                                                           final index = paymentGetApiController.paymentgetwayapi!.couponList!.indexOf(coupon);
                    //                                                           if (index != -1) {
                    //                                                             couponadd[index] = true;
                    //                                                           }

                    //                                                           vihicalrice = vihicalrice - double.parse(coupon.discountAmount.toString());
                    //                                                         });

                    //                                                         Get.back(result: {
                    //                                                           "coupAdded": coupon.title,
                    //                                                           "couponid": coupon.id.toString(),
                    //                                                         });
                    //                                                       }
                    //                                                     } else {
                    //                                                       Get.snackbar(
                    //                                                           "Invalid",
                    //                                                           "Coupon code not found");
                    //                                                     }
                    //                                                   },
                    //                                                   child:
                    //                                                       Text(
                    //                                                     'Apply',
                    //                                                     style: GoogleFonts
                    //                                                         .roboto(
                    //                                                       color:
                    //                                                           theamcolor,
                    //                                                       fontWeight:
                    //                                                           FontWeight.bold,
                    //                                                       fontSize:
                    //                                                           16,
                    //                                                     ),
                    //                                                   ),
                    //                                                 ),
                    //                                               ),
                    //                                             ),
                    //                                             style: TextStyle(
                    //                                                 fontFamily:
                    //                                                     AppFonts
                    //                                                         .fontFamily,
                    //                                                 fontSize:
                    //                                                     16.0,
                    //                                                 color: Colors
                    //                                                     .black),
                    //                                           ),

                    //                                           const SizedBox(
                    //                                               height: 30.0),

                    //                                           Text(
                    //                                             "Offers".tr,
                    //                                             style: TextStyle(
                    //                                                 fontFamily:
                    //                                                     AppFonts
                    //                                                         .fontFamily,
                    //                                                 color: notifier
                    //                                                     .textColor,
                    //                                                 fontSize:
                    //                                                     20),
                    //                                           ),
                    //                                           const SizedBox(
                    //                                               height: 20),

                    //                                           // Expanded(
                    //                                           //   child: ListView
                    //                                           //       .builder(
                    //                                           //     itemCount:
                    //                                           //         filteredCoupons
                    //                                           //             .length,
                    //                                           //     itemBuilder:
                    //                                           //         (context,
                    //                                           //             index) {
                    //                                           //       final coupon =
                    //                                           //           filteredCoupons[
                    //                                           //               index];

                    //                                           //       return Container(
                    //                                           //         margin: const EdgeInsets
                    //                                           //             .only(
                    //                                           //             bottom:
                    //                                           //                 10),
                    //                                           //         decoration:
                    //                                           //             BoxDecoration(
                    //                                           //           color: notifier
                    //                                           //               .containercolore,
                    //                                           //           borderRadius: const BorderRadius
                    //                                           //               .all(
                    //                                           //               Radius.circular(15)),
                    //                                           //           border: Border.all(
                    //                                           //               color:
                    //                                           //                   Colors.grey.withOpacity(0.4)),
                    //                                           //         ),
                    //                                           //         child:
                    //                                           //             Padding(
                    //                                           //           padding: const EdgeInsets
                    //                                           //               .all(
                    //                                           //               15),
                    //                                           //           child:
                    //                                           //               Row(
                    //                                           //             crossAxisAlignment:
                    //                                           //                 CrossAxisAlignment.start,
                    //                                           //             children: [
                    //                                           //               // Coupon details
                    //                                           //               Column(
                    //                                           //                 crossAxisAlignment: CrossAxisAlignment.start,
                    //                                           //                 children: [
                    //                                           //                   Text(
                    //                                           //                     coupon.title ?? "",
                    //                                           //                     style: TextStyle(
                    //                                           //                       fontFamily: AppFonts.fontFamily,
                    //                                           //                       color: notifier.textColor,
                    //                                           //                       fontWeight: FontWeight.bold,
                    //                                           //                       fontSize: 18,
                    //                                           //                     ),
                    //                                           //                   ),
                    //                                           //                   const SizedBox(height: 5),
                    //                                           //                   Text(
                    //                                           //                     coupon.subTitle ?? "",
                    //                                           //                     style: TextStyle(fontFamily: AppFonts.fontFamily, color: Colors.grey),
                    //                                           //                   ),
                    //                                           //                   const SizedBox(height: 10),
                    //                                           //                   Row(
                    //                                           //                     children: [
                    //                                           //                       Text(
                    //                                           //                         "Coupon Code: ".tr,
                    //                                           //                         style: TextStyle(fontFamily: AppFonts.fontFamily, color: notifier.textColor),
                    //                                           //                       ),
                    //                                           //                       Text(
                    //                                           //                         coupon.code ?? "",
                    //                                           //                         style: TextStyle(fontFamily: AppFonts.fontFamily, color: theamcolor, fontWeight: FontWeight.bold),
                    //                                           //                       ),
                    //                                           //                     ],
                    //                                           //                   ),
                    //                                           //                   const SizedBox(height: 6),
                    //                                           //                   Text(
                    //                                           //                     "AVAILABLE Until ${coupon.endDate.toString().split(" ").first}".tr,
                    //                                           //                     style: TextStyle(fontFamily: AppFonts.fontFamily, color: notifier.textColor),
                    //                                           //                   ),
                    //                                           //                   const SizedBox(height: 15),
                    //                                           //                 ],
                    //                                           //               ),
                    //                                           //               const Spacer(),

                    //                                           //               // Apply / Remove button
                    //                                           //               couponadd[index] == true
                    //                                           //                   ? InkWell(
                    //                                           //                       onTap: () {
                    //                                           //                         setState(() {
                    //                                           //                           couponadd[index] = false;
                    //                                           //                           dropprice = mainamount;
                    //                                           //                           vihicalrice = double.parse(mainamount);
                    //                                           //                           couponname = "";
                    //                                           //                           couponId = "";
                    //                                           //                           Get.back(result: {
                    //                                           //                             "coupAdded": "",
                    //                                           //                             "couponid": "",
                    //                                           //                           });
                    //                                           //                         });
                    //                                           //                       },
                    //                                           //                       child: Container(
                    //                                           //                         height: 45,
                    //                                           //                         width: 100,
                    //                                           //                         decoration: BoxDecoration(
                    //                                           //                           color: const Color(0xFFFFE6E6),
                    //                                           //                           borderRadius: BorderRadius.circular(30),
                    //                                           //                         ),
                    //                                           //                         child: Center(
                    //                                           //                           child: Text(
                    //                                           //                             "Remove".tr,
                    //                                           //                             style: TextStyle(fontFamily: AppFonts.fontFamily, color: Colors.red),
                    //                                           //                           ),
                    //                                           //                         ),
                    //                                           //                       ),
                    //                                           //                     )
                    //                                           //                   : InkWell(
                    //                                           //                       onTap: () {
                    //                                           //                         if (vihicalrice >= double.parse(coupon.minAmount.toString())) {
                    //                                           //                           setState(() {
                    //                                           //                             couponAmt = int.parse(coupon.discountAmount.toString());
                    //                                           //                             couponname = coupon.title.toString();
                    //                                           //                             for (int i = 0; i < couponadd.length; i++) {
                    //                                           //                               couponadd[i] = false;
                    //                                           //                             }
                    //                                           //                             couponadd[index] = true;
                    //                                           //                             vihicalrice = vihicalrice - double.parse(coupon.discountAmount!);
                    //                                           //                             couponId = coupon.id.toString();

                    //                                           //                             Get.back(result: {
                    //                                           //                               "coupAdded": coupon.title,
                    //                                           //                               "couponid": coupon.id.toString(),
                    //                                           //                             });
                    //                                           //                           });
                    //                                           //                         }
                    //                                           //                       },
                    //                                           //                       child: Container(
                    //                                           //                         height: 45,
                    //                                           //                         width: 100,
                    //                                           //                         decoration: BoxDecoration(
                    //                                           //                           color: const Color(0xFFFFE6E6),
                    //                                           //                           borderRadius: BorderRadius.circular(30),
                    //                                           //                         ),
                    //                                           //                         child: Center(
                    //                                           //                           child: Text(
                    //                                           //                             "Apply".tr,
                    //                                           //                             style: TextStyle(
                    //                                           //                               fontFamily: AppFonts.fontFamily,
                    //                                           //                               color: double.parse(coupon.minAmount!) < double.parse(mainamount) ? theamcolor : Colors.grey,
                    //                                           //                             ),
                    //                                           //                           ),
                    //                                           //                         ),
                    //                                           //                       ),
                    //                                           //                     ),
                    //                                           //             ],
                    //                                           //           ),
                    //                                           //         ),
                    //                                           //       );
                    //                                           //     },
                    //                                           //   ),
                    //                                           // ),

                    //                                         ],
                    //                                       ),
                    //                                     ),
                    //                                   ),
                    //                                 ),
                    //                               );
                    //                             },
                    //                           );
                    //                         },
                    //                       ).then(
                    //                         (value) {
                    //                           if (value != null) {
                    //                             setState(() {
                    //                               couponname =
                    //                                   value["coupAdded"];
                    //                               couponId = value["couponid"];
                    //                             });
                    //                           }
                    //                         },
                    //                       );
                    //                     },
                    //                   ),
                    //                 );
                    //               }),
                    //               const SizedBox(width: 15.0),
                    //               StatefulBuilder(builder: (context, setState) {
                    //                 return Expanded(
                    //                   child: _buildActionButton(
                    //                     context,
                    //                     label: paymentname == ''
                    //                         ? 'Cash'
                    //                         : paymentname,
                    //                     iconPath: 'assets/images/MoneyWavy.png',
                    //                     onTap: () async {
                    //                       final result =
                    //                           await showModalBottomSheet(
                    //                         // isDismissible: false,
                    //                         shape: const RoundedRectangleBorder(
                    //                           borderRadius: BorderRadius.only(
                    //                               topLeft: Radius.circular(15),
                    //                               topRight:
                    //                                   Radius.circular(15)),
                    //                         ),
                    //                         context: context,
                    //                         builder: (BuildContext context) {
                    //                           return StatefulBuilder(
                    //                               builder: (context, setState) {
                    //                             if (payment == null ||
                    //                                 payment == 0) {
                    //                               final cash =
                    //                                   paymentGetApiController
                    //                                       .paymentgetwayapi!
                    //                                       .paymentList!
                    //                                       .firstWhere((item) =>
                    //                                           item.name!
                    //                                               .toLowerCase() ==
                    //                                           "cash");
                    //                               payment = cash.id!;
                    //                               paymentname = cash.name!;
                    //                             }

                    //                             return ClipRRect(
                    //                               borderRadius:
                    //                                   const BorderRadius.only(
                    //                                       topLeft:
                    //                                           Radius.circular(
                    //                                               15),
                    //                                       topRight:
                    //                                           Radius.circular(
                    //                                               15)),
                    //                               child: Scaffold(
                    //                                 backgroundColor:
                    //                                     notifier.background,
                    //                                 floatingActionButtonLocation:
                    //                                     FloatingActionButtonLocation
                    //                                         .centerDocked,
                    //                                 floatingActionButton:
                    //                                     Padding(
                    //                                   padding:
                    //                                       const EdgeInsets.only(
                    //                                           bottom: 10,
                    //                                           left: 10,
                    //                                           right: 10),
                    //                                   child: CommonButton(
                    //                                       containcolore:
                    //                                           theamcolor,
                    //                                       onPressed1: () {
                    //                                         Navigator.pop(
                    //                                             context,
                    //                                             paymentname);
                    //                                       },
                    //                                       txt1: "CONTINUE".tr,
                    //                                       context: context),
                    //                                 ),
                    //                                 body: Container(
                    //                                   // height: 450,
                    //                                   decoration: BoxDecoration(
                    //                                     color: notifier
                    //                                         .containercolore,
                    //                                     borderRadius:
                    //                                         BorderRadius.only(
                    //                                             topLeft: Radius
                    //                                                 .circular(
                    //                                                     15),
                    //                                             topRight: Radius
                    //                                                 .circular(
                    //                                                     15)),
                    //                                   ),
                    //                                   child: Padding(
                    //                                     padding:
                    //                                         const EdgeInsets
                    //                                             .only(
                    //                                             left: 10,
                    //                                             right: 10,
                    //                                             bottom: 50),
                    //                                     child: Column(
                    //                                       mainAxisAlignment:
                    //                                           MainAxisAlignment
                    //                                               .start,
                    //                                       crossAxisAlignment:
                    //                                           CrossAxisAlignment
                    //                                               .center,
                    //                                       mainAxisSize:
                    //                                           MainAxisSize.min,
                    //                                       children: <Widget>[
                    //                                         const SizedBox(
                    //                                           height: 13,
                    //                                         ),
                    //                                         Text(
                    //                                             'Select your Payment'
                    //                                                 .tr,
                    //                                             style: TextStyle(
                    //                                                 fontFamily:
                    //                                                     AppFonts
                    //                                                         .fontFamily,
                    //                                                 fontSize:
                    //                                                     18,
                    //                                                 color: notifier
                    //                                                     .textColor)),
                    //                                         const SizedBox(
                    //                                           height: 10,
                    //                                         ),
                    //                                         walleteamount == 0
                    //                                             ? const SizedBox()
                    //                                             : Row(
                    //                                                 children: [
                    //                                                   SvgPicture
                    //                                                       .asset(
                    //                                                     "assets/svgpicture/wallet.svg",
                    //                                                     height:
                    //                                                         30,
                    //                                                     color:
                    //                                                         theamcolor,
                    //                                                   ),
                    //                                                   const SizedBox(
                    //                                                     width:
                    //                                                         10,
                    //                                                   ),
                    //                                                   Text(
                    //                                                     "My Wallet ($currencyy$walleteamount)",
                    //                                                     style: TextStyle(
                    //                                                         fontFamily:
                    //                                                             AppFonts.fontFamily,
                    //                                                         color: notifier.textColor),
                    //                                                   ),
                    //                                                   const Spacer(),
                    //                                                   Transform
                    //                                                       .scale(
                    //                                                     scale:
                    //                                                         0.8,
                    //                                                     child:
                    //                                                         CupertinoSwitch(
                    //                                                       value:
                    //                                                           switchValue,
                    //                                                       activeColor:
                    //                                                           theamcolor,
                    //                                                       onChanged:
                    //                                                           (bool value) {
                    //                                                         setState(() {
                    //                                                           switchValue = value;
                    //                                                         });
                    //                                                       },
                    //                                                     ),
                    //                                                   )
                    //                                                 ],
                    //                                               ),
                    //                                         const SizedBox(
                    //                                           height: 10,
                    //                                         ),
                    //                                         Expanded(
                    //                                           child: ListView
                    //                                               .separated(
                    //                                                   separatorBuilder:
                    //                                                       (context,
                    //                                                           index) {
                    //                                                     return const SizedBox(
                    //                                                         width:
                    //                                                             0);
                    //                                                   },
                    //                                                   shrinkWrap:
                    //                                                       true,
                    //                                                   scrollDirection:
                    //                                                       Axis
                    //                                                           .vertical,
                    //                                                   itemCount: paymentGetApiController
                    //                                                       .paymentgetwayapi!
                    //                                                       .paymentList!
                    //                                                       .length,
                    //                                                   itemBuilder:
                    //                                                       (BuildContext context,
                    //                                                           int index) {
                    //                                                     return InkWell(
                    //                                                       onTap:
                    //                                                           () {
                    //                                                         setState(() {
                    //                                                           // payment = index;
                    //                                                           payment = paymentGetApiController.paymentgetwayapi!.paymentList![index].id!;
                    //                                                           paymentname = paymentGetApiController.paymentgetwayapi!.paymentList![index].name!;
                    //                                                           paymentType = paymentname;
                    //                                                           // paymentmethodId = paymentGetApiController.paymentgetwayapi!.paymentdata[index].id;
                    //                                                         });
                    //                                                       },
                    //                                                       child: paymentGetApiController.paymentgetwayapi!.paymentList![index].status == "0"
                    //                                                           ? const SizedBox()
                    //                                                           : Container(
                    //                                                               height: 90,
                    //                                                               margin: const EdgeInsets.only(left: 10, right: 10, top: 6, bottom: 6),
                    //                                                               padding: const EdgeInsets.all(5),
                    //                                                               decoration: BoxDecoration(
                    //                                                                 // color: Colors.yellowAccent,
                    //                                                                 // border: Border.all(color: payment == paymentGetApiController.paymentgetwayapi!.paymentList![index].id! ? theamcolore : Colors.grey.withOpacity(0.4)),
                    //                                                                 borderRadius: BorderRadius.circular(15),
                    //                                                               ),
                    //                                                               child: Center(
                    //                                                                 child: ListTile(
                    //                                                                   leading: Transform.translate(
                    //                                                                     offset: const Offset(-5, 0),
                    //                                                                     child: Container(
                    //                                                                       height: 60,
                    //                                                                       width: 60,
                    //                                                                       decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.grey.withOpacity(0.4)), image: DecorationImage(image: NetworkImage('${Config.imageurl}${paymentGetApiController.paymentgetwayapi!.paymentList![index].image}'))),
                    //                                                                     ),
                    //                                                                   ),
                    //                                                                   title: Padding(
                    //                                                                     padding: const EdgeInsets.only(bottom: 4),
                    //                                                                     child: Text(
                    //                                                                       paymentGetApiController.paymentgetwayapi!.paymentList![index].name.toString(),
                    //                                                                       style: TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 16, color: notifier.textColor),
                    //                                                                       maxLines: 2,
                    //                                                                     ),
                    //                                                                   ),
                    //                                                                   subtitle: Padding(
                    //                                                                     padding: const EdgeInsets.only(bottom: 4),
                    //                                                                     child: Text(
                    //                                                                       paymentGetApiController.paymentgetwayapi!.paymentList![index].subTitle.toString(),
                    //                                                                       style: TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 12, color: notifier.textColor),
                    //                                                                       maxLines: 2,
                    //                                                                     ),
                    //                                                                   ),
                    //                                                                   trailing: Transform.scale(
                    //                                                                     scale: 1.4,
                    //                                                                     child: Radio(
                    //                                                                       value: payment == paymentGetApiController.paymentgetwayapi!.paymentList![index].id! ? true : false,
                    //                                                                       fillColor: MaterialStatePropertyAll(theamcolor),
                    //                                                                       groupValue: true,
                    //                                                                       onChanged: (value) {
                    //                                                                         print(value);
                    //                                                                         setState(() {
                    //                                                                           payment = paymentGetApiController.paymentgetwayapi!.paymentList![index].id!;
                    //                                                                           paymentname = paymentGetApiController.paymentgetwayapi!.paymentList![index].name!;
                    //                                                                           paymentType = paymentname;
                    //                                                                           selectedOption = value.toString();
                    //                                                                           selectBoring = paymentGetApiController.paymentgetwayapi!.paymentList![index].image.toString();
                    //                                                                         });
                    //                                                                       },
                    //                                                                     ),
                    //                                                                   ),
                    //                                                                 ),
                    //                                                               ),
                    //                                                             ),
                    //                                                     );
                    //                                                   }),
                    //                                         ),
                    //                                       ],
                    //                                     ),
                    //                                   ),
                    //                                 ),
                    //                               ),
                    //                             );
                    //                           });
                    //                         },
                    //                       );
                    //                       if (result != null) {
                    //                         setState(() {
                    //                           paymentname = result;
                    //                         });
                    //                       }
                    //                     },
                    //                   ),
                    //                 );
                    //               }),
                    //             ],
                    //           ),
                    //         ),
                    //         modual_calculateController.isLoading ||
                    //                 vihicalCalculateController.isLoading
                    //             ? Center(
                    //                 child: CircularProgressIndicator(
                    //                   color: theamcolor,
                    //                 ),
                    //               )
                    //             : select == -1
                    //                 ? CommonButton(
                    //                     containcolore:
                    //                         theamcolor.withOpacity(0.1),
                    //                     onPressed1: () {},
                    //                     context: context,
                    //                     txt1: "Select Vehicle")
                    //                 : CommonButton(
                    //                     containcolore: theamcolor,
                    //                     onPressed1: () {
                    //                       // socket.close();
                    //                       if (select == -2) {
                    //                         Navigator.push(
                    //                           context,
                    //                           MaterialPageRoute(
                    //                             builder: (context) =>
                    //                                 CourierHomeScreen(
                    //                               latpic: latitudepick,
                    //                               longpic: longitudepick,
                    //                               latdrop: latitudedrop,
                    //                               longdrop: longitudedrop,
                    //                               destinationlat:
                    //                                   destinationlat,
                    //                               couponId: couponId,
                    //                               payment: payment.toString(),
                    //                               driverId:
                    //                                   parcelCalculateApiController
                    //                                       .parcelCalculateModel!
                    //                                       .driverId,
                    //                             ),
                    //                           ),
                    //                         );

                    //                         // showModalBottomSheet(
                    //                         //   context: context,
                    //                         //   showDragHandle: false,
                    //                         //   isScrollControlled: true,
                    //                         //   shape:
                    //                         //       const RoundedRectangleBorder(
                    //                         //     borderRadius:
                    //                         //         BorderRadius.vertical(
                    //                         //             top: Radius.circular(
                    //                         //                 30.0)),
                    //                         //   ),
                    //                         //   builder: (BuildContext context) {
                    //                         //     return AddReceiverDetailsBottomSheet(
                    //                         //       couponId: couponId,
                    //                         //       payment: payment.toString(),
                    //                         //       driverId:
                    //                         //           parcelCalculateApiController
                    //                         //               .parcelCalculateModel!
                    //                         //               .driverId,
                    //                         //     );
                    //                         //   },
                    //                         // );
                    //                       } else {
                    //                         tipController.selectedTip.value = 0;
                    //                         tipPrice = 0.0;

                    //                         homeWalletApiController
                    //                             .homwwalleteApi(
                    //                                 uid: useridgloable
                    //                                     .toString(),
                    //                                 context: context)
                    //                             .then(
                    //                           (value) {
                    //                             print(
                    //                                 "{{{{{[wallete}}}}}]:-- ${value["wallet_amount"]}");
                    //                             walleteamount = double.parse(
                    //                                 value["wallet_amount"] ??
                    //                                     '0');
                    //                             print(
                    //                                 "[[[[[[[[[[[[[walleteamount]]]]]]]]]]]]]:-- ($walleteamount)");
                    //                           },
                    //                         );

                    //                         print(
                    //                             "pickupadd title:- ${picktitle == "" ? addresspickup : picktitle}");
                    //                         print(
                    //                             "pickupadd sub :- $picksubtitle");
                    //                         print(
                    //                             "dropadd title :- $droptitle");
                    //                         print(
                    //                             "dropadd sub :- $dropsubtitle");
                    //                         print("list sub :- $droptitlelist");
                    //                         print(
                    //                             "99999999999999999999999999 :- ${vihicalCalculateController.vihicalCalculateModel!.driverId}");
                    //                         print("22222222222222 :- $payment");
                    //                         print(
                    //                             "222222mroal22222222 :- $mroal");

                    //                         percentValue.clear();
                    //                         percentValue = [];
                    //                         for (int i = 0; i < 4; i++) {
                    //                           percentValue.add(0);
                    //                         }
                    //                         setState(() {
                    //                           currentStoryIndex = 0;
                    //                           loadertimer = false;
                    //                         });

                    //                         addVihicalCalculateController
                    //                             .addvihicalcalculateApi(
                    //                                 bidd_auto_status: "false",
                    //                                 pickupadd: {
                    //                                   "title":
                    //                                       "${picktitle == "" ? addresspickup : picktitle}",
                    //                                   "subt": picksubtitle
                    //                                 },
                    //                                 dropadd: {
                    //                                   "title": droptitle,
                    //                                   "subt": dropsubtitle
                    //                                 },
                    //                                 droplistadd: droptitlelist,
                    //                                 context: context,
                    //                                 uid: useridgloable
                    //                                     .toString(),
                    //                                 // uid: "",
                    //                                 tot_km: "$totalkm",
                    //                                 vehicle_id: vehicle_id,
                    //                                 tot_minute: tot_time,
                    //                                 tot_hour: tot_hour,
                    //                                 m_role: mroal,
                    //                                 coupon_id: couponId,
                    //                                 payment_id: "$payment",
                    //                                 driverid:
                    //                                     vihicalCalculateController
                    //                                         .vihicalCalculateModel!
                    //                                         .driverId!,
                    //                                 price: "$vihicalrice",
                    //                                 pickup:
                    //                                     "$latitudepick,$longitudepick",
                    //                                 drop:
                    //                                     "$latitudedrop,$longitudedrop",
                    //                                 droplist: onlypass)
                    //                             .then(
                    //                           (value) {
                    //                             print("+++++${value["id"]}");
                    //                             setState(() {});
                    //                             request_id =
                    //                                 value["id"].toString();
                    //                             socateempt();
                    //                           },
                    //                         );
                    //                         commonbottomsheetrequestsend(
                    //                             context: context,
                    //                             uid: useridgloable.toString());
                    //                       }
                    //                     },
                    //                     context: context,
                    //                     txt1: "Book $vihicalname")
                    //       ],
                    //     ),
                    //   ),
                    // ),
                  ],
                );
        }),
        body: Stack(
          children: [
            GoogleMap(
              // initialCameraPosition: _getAdjustedCameraPosition(),
              initialCameraPosition: CameraPosition(
                // Use midpoint between pickup and drop as initial target
                target: LatLng(
                  (widget.latpic + widget.latdrop) / 2,
                  (widget.longpic + widget.longdrop) / 2,
                ),
                zoom: 13.5, // Start with a slightly zoomed out view
              ),
              myLocationEnabled: true,
              myLocationButtonEnabled: false, // Disable default location button
              tiltGesturesEnabled: true,
              compassEnabled: true,
              scrollGesturesEnabled: true,
              zoomGesturesEnabled: true,
              // zoomControlsEnabled: false, // Disable default zoom controls
              // rotateGesturesEnabled: true,
              // mapToolbarEnabled: false, // Disable map toolbar
              // buildingsEnabled: true,
              // indoorViewEnabled: false, // Disable indoor view if not needed
              // trafficEnabled: false, // Disab
              onMapCreated: (controller) {
                controller.setMapStyle(themeForMap);
                _onMapCreated(controller);
              },
              markers: Set<Marker>.of(markers.values),
              polylines: Set<Polyline>.of(polylines.values),
            ),

            // Address labels above markers - show automatically
            if (_pickupOverlayPosition != null)
              Positioned(
                left: _pickupOverlayPosition!.dx,
                top: _pickupOverlayPosition!.dy,
                child: IgnorePointer(
                  child: _buildAddressLabel(
                    title:
                        picktitle.isEmpty ? pickupcontroller.text : picktitle,
                    subtitle: picksubtitle,
                    color: Colors.green,
                  ),
                ),
              ),

            if (_dropOverlayPosition != null)
              Positioned(
                left: _dropOverlayPosition!.dx,
                top: _dropOverlayPosition!.dy,
                child: IgnorePointer(
                  child: _buildAddressLabel(
                    title: droptitle.isEmpty ? dropcontroller.text : droptitle,
                    subtitle: dropsubtitle,
                    color: Colors.red,
                  ),
                ),
              ),

            // Padding(
            //   padding: const EdgeInsets.only(left: 15, top: 40),
            //   child: InkWell(
            //     onTap: () {
            //       // Get.back();
            //       Get.offAll(BottomNavBarScreen());
            //     },
            //     child: Container(
            //       height: 46,
            //       width: 46,
            //       decoration: BoxDecoration(
            //         color: notifier.containercolore,
            //         shape: BoxShape.circle,
            //       ),
            //       child: Center(
            //           child: Image(
            //         image: AssetImage("assets/arrow-left.png"),
            //         height: 24,
            //         color: notifier.textColor,
            //       )),
            //     ),
            //   ),
            // ),
          ],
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
    return Container(
      padding: EdgeInsets.all(12),
      margin: EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color:
            selected ? theamcolore.withOpacity(0.06) : notifier.containercolore,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? theamcolore : Colors.grey.shade200,
          width: selected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: selected ? theamcolore.withOpacity(0.12) : Colors.black12,
            blurRadius: 6,
            offset: Offset(0, 2),
          )
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: Colors.grey.shade100,
            child: Center(
              child: Text(
                "📦",
                style: const TextStyle(fontSize: 24),
              ),
            ),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Courier",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: notifier.textColor,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            color: Colors.green.shade700,
                            size: 11,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${time}m',
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              color: Colors.green.shade700,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  ],
                ),
                SizedBox(height: 4),
                Text(
                  "Fast parcel delivery",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "₹$price",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: selected ? theamcolore : notifier.textColor,
                ),
              ),
              if (selected)
                Container(
                  margin: EdgeInsets.only(top: 4),
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    "Selected",
                    style: TextStyle(fontSize: 10, color: Colors.white),
                  ),
                )
            ],
          )
        ],
      ),
    );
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
