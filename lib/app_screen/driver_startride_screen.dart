// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:poolpal/common_code/common_button.dart' show showAppToast;
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:poolpal/api_code/vihical_driver_detail_api_controller.dart';
import 'package:poolpal/api_code/vihical_ride_cancel.dart';
import 'package:poolpal/app_screen/driver_detail_screen.dart';
import 'package:poolpal/app_screen/goods_ride_options.dart';
import 'package:poolpal/app_screen/my_ride_screen.dart';
import 'package:poolpal/app_screen/myride_new_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/distance_tracking_widget.dart';
import '../chat_code/chat_screen.dart';
import '../common_code/common_flow_screen.dart';
import '../common_code/config.dart';
import 'dart:async';
import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'dart:ui' as ui;
import '../timer_screen.dart';
import 'home_screen.dart';
import 'map_screen.dart';

Future<Uint8List> resizeImage(Uint8List data,
    {required int targetWidth, required int targetHeight}) async {
  // Decode the image
  final ui.Codec codec = await ui.instantiateImageCodec(data);
  final ui.FrameInfo frameInfo = await codec.getNextFrame();

  // Original dimensions
  final int originalWidth = frameInfo.image.width;
  final int originalHeight = frameInfo.image.height;

  // Calculate the aspect ratio
  final double aspectRatio = originalWidth / originalHeight;

  // Determine the dimensions to maintain the aspect ratio
  int resizedWidth, resizedHeight;
  if (originalWidth > originalHeight) {
    resizedWidth = targetWidth;
    resizedHeight = (targetWidth / aspectRatio).round();
  } else {
    resizedHeight = targetHeight;
    resizedWidth = (targetHeight * aspectRatio).round();
  }

  // Resize image
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder);
  final Size size = Size(resizedWidth.toDouble(), resizedHeight.toDouble());
  final Rect rect = Rect.fromLTWH(0.0, 0.0, size.width, size.height);

  // Paint image
  final Paint paint = Paint()..isAntiAlias = true;
  canvas.drawImageRect(
      frameInfo.image,
      Rect.fromLTWH(
          0.0, 0.0, originalWidth.toDouble(), originalHeight.toDouble()),
      rect,
      paint);

  final ui.Image resizedImage =
      await recorder.endRecording().toImage(resizedWidth, resizedHeight);

  final ByteData? resizedByteData =
      await resizedImage.toByteData(format: ImageByteFormat.png);
  return resizedByteData!.buffer.asUint8List();
}

bool expandMore = false;
int? _selectedTipAmount;

VihicalCancelRideApiController vihicalCancelRideApiController =
    Get.put(VihicalCancelRideApiController());

Future<Uint8List> getNetworkImage(String path,
    {int targetWidth = 50, int targetHeight = 50}) async {
  final completer = Completer<ImageInfo>();
  var image = NetworkImage(path);
  image.resolve(const ImageConfiguration()).addListener(
        ImageStreamListener((info, _) => completer.complete(info)),
      );
  final ImageInfo imageInfo = await completer.future;

  final ByteData? byteData = await imageInfo.image.toByteData(
    format: ImageByteFormat.png,
  );

  Uint8List resizedImage = await resizeImage(Uint8List.view(byteData!.buffer),
      targetWidth: targetWidth, targetHeight: targetHeight);
  return resizedImage;
}

// List multipledropaddress = [];

class DriverStartrideScreen extends StatefulWidget {
  final double? lat;
  final double? long;
  final String? image;
  final List<PointLatLng>? droppointstartscreen;
  final String? driver_id;
  final String? request_id;
  final bool? timervarable;
  final String? totaldrophour;
  final String? totaldropmint;
  final String? totaldropsecound;
  final String? drivername;
  final String? drivercountrycode;
  final String? driverphonenumber;
  const DriverStartrideScreen(
      {super.key,
      this.lat,
      this.long,
      this.image,
      this.droppointstartscreen,
      this.driver_id,
      this.request_id,
      this.timervarable,
      this.totaldrophour,
      this.totaldropmint,
      this.totaldropsecound,
      this.drivername,
      this.drivercountrycode,
      this.driverphonenumber});

  @override
  State<DriverStartrideScreen> createState() => _DriverStartrideScreenState();
}

class _DriverStartrideScreenState extends State<DriverStartrideScreen> {
  // Start Ride Map And Poliline Code

  Map<MarkerId, Marker> markers = {};
  Map<PolylineId, Polyline> polylines = {};
  PolylinePoints polylinePoints = PolylinePoints();

  // Full decoded route — set once by getDirections, trimmed each location update.
  List<LatLng> _fullRoute = [];
  int _lastSegIdx = 0;

  static const _kEarthR = 6371000.0;

  static LatLng _projectOnSeg(LatLng p, LatLng a, LatLng b) {
    double r(double d) => d * 3.14159265358979 / 180.0;
    final ax = (a.longitude - p.longitude) * r(1) * _kEarthR * (1 - r(p.latitude) * r(p.latitude) / 2);
    final ay = (a.latitude - p.latitude) * r(1) * _kEarthR;
    final bx = (b.longitude - a.longitude) * r(1) * _kEarthR * (1 - r(a.latitude) * r(a.latitude) / 2);
    final by = (b.latitude - a.latitude) * r(1) * _kEarthR;
    final lenSq = bx * bx + by * by;
    if (lenSq == 0) return a;
    final tc = ((-ax * bx + -ay * by) / lenSq).clamp(0.0, 1.0);
    return LatLng(a.latitude + tc * (b.latitude - a.latitude),
        a.longitude + tc * (b.longitude - a.longitude));
  }

  static double _dist(LatLng p, LatLng q) {
    double r(double d) => d * 3.14159265358979 / 180.0;
    final dlat = (q.latitude - p.latitude) * r(1) * _kEarthR;
    final dlon = (q.longitude - p.longitude) * r(1) * _kEarthR * (1 - r(p.latitude) * r(p.latitude) / 2);
    return (dlat * dlat + dlon * dlon) < 0 ? 0 : _kEarthR * r(1) * ((dlat * dlat + dlon * dlon) / (_kEarthR * _kEarthR * r(1) * r(1)));
  }

  /// Trim _fullRoute from [driverPos] onward and redraw polyline — no API call needed.
  void _trimPolylineToDriver(LatLng driverPos) {
    final full = _fullRoute;
    if (full.length < 2) return;
    final len = full.length;
    if (_lastSegIdx >= len - 1) _lastSegIdx = 0;

    final scanStart = (_lastSegIdx - 5).clamp(0, len - 2);
    final scanEnd = (_lastSegIdx + 40).clamp(0, len - 2);

    int bestIdx = scanStart;
    double bestDist = double.infinity;
    LatLng bestProj = full[scanStart];

    for (int i = scanStart; i <= scanEnd; i++) {
      final proj = _projectOnSeg(driverPos, full[i], full[i + 1]);
      double r(double d) => d * 3.14159265358979 / 180.0;
      final dlat = (proj.latitude - driverPos.latitude) * r(1) * _kEarthR;
      final dlon = (proj.longitude - driverPos.longitude) * r(1) * _kEarthR;
      final d = dlat * dlat + dlon * dlon;
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
        bestProj = proj;
      }
    }
    _lastSegIdx = bestIdx;

    final trimmed = <LatLng>[
      driverPos,
      bestProj,
      for (int i = bestIdx + 1; i < len; i++) full[i],
    ];

    const id = PolylineId('poly');
    final existing = polylines[id];
    if (existing != null) {
      polylines[id] = existing.copyWith(pointsParam: trimmed);
    } else {
      polylines[id] = Polyline(
        polylineId: id,
        color: const Color(0xFF1A73E8),
        points: trimmed,
        width: 5,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
      );
    }
    if (mounted) setState(() {});
  }

  // void _onMapCreated(GoogleMapController controller) async {}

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
    final Uint8List markIcon = await getImages("assets/pickup.png", 80);
    MarkerId markerId = MarkerId(id);
    Marker marker = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(markIcon),
      position: position,
    );
    markers[markerId] = marker;
  }

  _addMarker3(String id) async {
    for (int a = 0; a < droppointstartscreen.length; a++) {
      final Uint8List markIcon = await getImages("assets/drop.png", 80);
      MarkerId markerId = MarkerId(id[a]);

      // Assuming _dropOffPoints[a] is of type PointLatLng, convert it to LatLng
      LatLng position = LatLng(
          droppointstartscreen[a].latitude, droppointstartscreen[a].longitude);

      Marker marker = Marker(
        markerId: markerId,
        icon: BitmapDescriptor.fromBytes(markIcon),
        position: position,
        onTap: () {
          showDialog(
            barrierColor: Colors.transparent,
            context: context,
            builder: (context) {
              return StatefulBuilder(
                builder: (context, setState) {
                  return Dialog(
                    alignment: const Alignment(0, -0.25),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    elevation: 0,
                    child: Container(
                      width: 50,
                      padding: EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        color: Colors.white,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${listdrop[a]["title"]}",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              color: Colors.black,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            "${listdrop[a]["subtitle"]}",
                            overflow: TextOverflow.ellipsis,
                            maxLines: 3,
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      );

      markers[markerId] = marker;
    }
  }

  GoogleMapController? _mapController;
  Completer<GoogleMapController> _controller = Completer();

// Replace your _onMapCreated function with this:
  void _onMapCreated(GoogleMapController controller) async {
    _controller.complete(controller);
    _mapController = controller;
    controller.setMapStyle(themeForMap);

    // Zoom to current and drop after map is created
    Future.delayed(Duration(milliseconds: 500), () {
      zoomToCurrentAndDrop();
    });
  }

// Replace your zoomToCurrentAndDrop function with this:
  void zoomToCurrentAndDrop() {
    if (_mapController == null) return;
    if (droppointstartscreen.isEmpty) return;

    final LatLng current = LatLng(livelat, livelong);
    final LatLng drop = LatLng(
      droppointstartscreen[0].latitude,
      droppointstartscreen[0].longitude,
    );

    // Calculate bounds correctly
    double minLat =
        current.latitude < drop.latitude ? current.latitude : drop.latitude;
    double maxLat =
        current.latitude > drop.latitude ? current.latitude : drop.latitude;
    double minLng =
        current.longitude < drop.longitude ? current.longitude : drop.longitude;
    double maxLng =
        current.longitude > drop.longitude ? current.longitude : drop.longitude;

    LatLngBounds bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    // Add padding calculation
    double padding = MediaQuery.of(context).size.width * 0.1; // 10% padding

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, padding),
    );
  }

// Add this function to update zoom when location changes
  void updateZoomOnLocationChange() {
    if (_mapController != null && droppointstartscreen.isNotEmpty) {
      Future.delayed(Duration(milliseconds: 300), () {
        zoomToCurrentAndDrop();
      });
    }
  }

  updatemarker(LatLng position, String id, String imageUrl) async {
    final Uint8List markIcon = await getNetworkImage(imageUrl);
    MarkerId markerId = MarkerId(id);
    Marker marker = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(markIcon),
      position: position,
    );
    markers[markerId] = marker;
    if (markers.containsKey(markerId)) {
      final Marker oldMarker = markers[markerId]!;
      // Create a new marker with the updated position, keeping other properties same
      final Marker updatedMarker = oldMarker.copyWith(
        positionParam: position, // Update the marker's position
      );
      markers[markerId] = updatedMarker;
      setState(() {});
    }
  }

  addPolyLine(List<LatLng> polylineCoordinates) {
    _fullRoute = List.of(polylineCoordinates);
    _lastSegIdx = 0;
    const id = PolylineId("poly");
    polylines[id] = Polyline(
      polylineId: id,
      color: const Color(0xFF1A73E8),
      points: polylineCoordinates,
      width: 5,
      startCap: Cap.roundCap,
      endCap: Cap.roundCap,
      jointType: JointType.round,
    );
  }

  Future getDirections(
      {required PointLatLng lat1,
      required List<PointLatLng> dropOffPoints}) async {
    List<LatLng> polylineCoordinates = [];
    List<PointLatLng> allPoints = [lat1, ...dropOffPoints];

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

  socketConnect() async {
    setState(() {});
    socket.connect();
    _connectSocket();
  }

  _connectSocket() async {
    setState(() {});

    socket.on('V_Driver_Location$useridgloable', (V_Driver_Location) {
      print("++++++ /V_Driver_Location111/ ++++ :---  $V_Driver_Location");
      print(
          "V_Driver_Location111 is of type: ${V_Driver_Location.runtimeType}");
      print("V_Driver_Location111 keys: ${V_Driver_Location.keys}");
      print("+++++V_Driver_Location111 userid+++++: $useridgloable");
      print("++++driver_id hhhh111 +++++: $driver_id");
      print(
          "++++ooooooooooooooooooooooooo111 +++++: ${V_Driver_Location["driver_location"]["image"]}");
      print(
          "++++oooooooooooooooooooooooooimagenetwork111 +++++: $imagenetwork");

      if (driver_id == V_Driver_Location["d_id"].toString()) {
        print("SuccessFully111");

        if (droppointstartscreen.isEmpty) {
          print("ififififi");
          socket.emit('drop_location_list', {
            'c_id': useridgloable,
            'd_id': driver_id,
            'r_id': request_id,
          });
        } else {
          livelat =
              double.parse(V_Driver_Location["driver_location"]["latitude"]);
          livelong =
              double.parse(V_Driver_Location["driver_location"]["longitude"]);
          imagenetwork =
              Config.fullImageUrl(V_Driver_Location["driver_location"]["image"]);

          print("****livelat****:-- ${livelat}");
          print("****livelong****:-- ${livelong}");

          print("elselese11");
          print("....::-- ${livelat}--${livelong}");
          print("*****:-- ${droppointstartscreen}");
          updatemarker(LatLng(livelat, livelong), "origin", imagenetwork);
          // Trim the existing decoded route instead of a full API refetch.
          _trimPolylineToDriver(LatLng(livelat, livelong));
          // Update zoom to fit new positions
          updateZoomOnLocationChange();
        }
      } else {
        print("UnSuccessFully111");
      }
    });

    socket.on('drop_location$useridgloable', (drop_location) {
      print("++++++ /drop_location_list/ ++++ :---  $drop_location");

      livelat = double.parse(drop_location["driver_location"]["latitude"]);
      livelong = double.parse(drop_location["driver_location"]["longitude"]);
      imagenetwork =
          Config.fullImageUrl(drop_location["driver_location"]["image"]);

      listdrop = [];
      listdrop = drop_location["drop_list"];

      for (int i = 0; i < listdrop.length; i++) {
        droppointstartscreen.add(PointLatLng(
            double.parse(drop_location["drop_list"][i]["latitude"]),
            double.parse(drop_location["drop_list"][i]["longitude"])));
      }

      updatemarker(LatLng(livelat, livelong), "origin", imagenetwork);
      for (int a = 0; a < droppointstartscreen.length; a++) {
        _addMarker3("destination");
      }
      if (_fullRoute.length >= 2) {
        _trimPolylineToDriver(LatLng(livelat, livelong));
      } else {
        // First time we have drop points — fetch the full route once.
        getDirections(
            lat1: PointLatLng(livelat, livelong),
            dropOffPoints: droppointstartscreen);
      }
      // Update zoom to fit new positions
      updateZoomOnLocationChange();
    });
  }

  String themeForMap = "";

  mapThemeStyle({required context}) {
    if (darkMode == true) {
      setState(() {
        DefaultAssetBundle.of(context)
            .loadString("assets/dark_mode_style.json")
            .then(
          (value) {
            setState(() {
              themeForMap = value;
            });
          },
        );
      });
    }
  }

  @override
  void initState() {
    socketConnect();
    _showCashPaymentReminderIfNeeded();

    print("================(${imagenetwork})");
    print("================1(${livelat})");
    print("================2(${livelong})");
    mapThemeStyle(context: context);
    updatemarker(LatLng(livelat, livelong), "origin", imagenetwork);
    for (int a = 0; a < droppointstartscreen.length; a++) {
      _addMarker3("destination");
    }
    getDirections(
        lat1: PointLatLng(livelat, livelong),
        dropOffPoints: droppointstartscreen);

    // Update zoom to fit new positions
    updateZoomOnLocationChange();
    ();

    // Removed duplicate 3-second timer — initial getDirections above is enough.

    print("================(${imagenetwork})");
    print("================1(${livelat})");
    print("================2(${livelong})");
    super.initState();
  }

  void _showCashPaymentReminderIfNeeded() {
    final isCash = paymentname.toLowerCase().contains('cash');
    if (!isCash) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.payments_outlined, size: 48, color: Color(0xFFE7BA34)),
              const SizedBox(height: 12),
              Text(
                "Pay with $paymentname",
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Please pay the driver at the end of the ride",
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "$globalcurrency $vihicalrice",
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE7BA34),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    "OK",
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _makingPhoneCall({required String number}) async {
    await Permission.phone.request();
    var status = await Permission.phone.status;

    if (!status.isGranted) {
      status = await Permission.phone.request();
    }

    if (status.isGranted) {
      var url = Uri.parse('tel:$number');
      if (await canLaunchUrl(url)) {
        await launchUrl(url);
      } else {
        throw 'Could not launch $url';
      }
    } else if (status.isPermanentlyDenied) {
      showAppToast("Please allow calls Permission");
      await openAppSettings();
    } else {
      showAppToast("Please allow calls Permission");
      await openAppSettings();
    }
  }

  ColorNotifier notifier = ColorNotifier();
  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) {
          Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => BottomNavBarScreen(selectvihical: false)),
            (route) => false,
          );
        }
      },
      child: GetBuilder<VihicalDriverDetailApiController>(
        builder: (vihicalDriverDetailApiController) {
      final detailModel =
          vihicalDriverDetailApiController.vihicalDriverDetailModel;
      final driverDetail = detailModel?.acceptedDDetail;

      if (detailModel == null || driverDetail == null) {
        return Scaffold(
          body: const Center(
              child: CircularProgressIndicator(
            color: Color(0xFF1A73E8),
          )),
        );
      }

      return Scaffold(
        extendBody: true,
        // backgroundColor: Colors.black,
        // backgroundColor: Colors.transparent,
        bottomNavigationBar: SafeArea(
          top: false,
          left: false,
          right: false,
          child: Container(
            height: 440,
            decoration: BoxDecoration(
              color: notifier.containercolore,
              borderRadius: BorderRadius.only(
                  topRight: Radius.circular(15), topLeft: Radius.circular(15)),
            ),
            child: Padding(
            padding: const EdgeInsets.all(15),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    height: 5,
                    width: 50,
                    decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.4),
                        borderRadius:
                            const BorderRadius.all(Radius.circular(10))),
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  Row(
                    children: [
                      Text(
                        "Heading to the destination".tr,
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: notifier.textColor),
                      ),
                      const Spacer(),
                      timervarable == false
                          ? SizedBox()
                          : TimerScreen(
                              hours: totaldrophour.isNotEmpty
                                  ? int.tryParse(totaldrophour) ?? 0
                                  : 0,
                              minutes: totaldropmint.isNotEmpty
                                  ? int.tryParse(totaldropmint) ?? 0
                                  : 0,
                              secound: totaldropsecound.isNotEmpty
                                  ? int.tryParse(totaldropsecound) ?? 0
                                  : 0,
                              bookingType: vihicalDriverDetailApiController
                                      .vihicalDriverDetailModel
                                      ?.acceptedDDetail
                                      ?.bookingType ??
                                  '',
                            ),
                    ],
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  if (listdrop.isNotEmpty)
                    DistanceEtaWidget(
                      fromLat: livelat,
                      fromLon: livelong,
                      toLat: listdrop[0]["latitude"] != null
                          ? double.parse(listdrop[0]["latitude"])
                          : 0.0,
                      toLon: listdrop[0]["longitude"] != null
                          ? double.parse(listdrop[0]["longitude"])
                          : 0.0,
                    ),

                  const SizedBox(
                    height: 10,
                  ),
                  Divider(
                    color: Colors.black.withOpacity(0.2),
                  ),
                  const SizedBox(height: 8),
                  // Clean Destination Display
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F4FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFCDD8FF),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A73E8),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Drop Off Location".tr,
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 12,
                                      color:
                                          notifier.textColor.withOpacity(0.6),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    listdrop.isEmpty
                                        ? "Loading..."
                                        : "${listdrop[0]["title"] ?? 'Unknown Destination'}",
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 16,
                                      color: notifier.textColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () {
                            commonbottomsheetcancelflow(
                                context: context, bookingType: true);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(
                                color: const Color(0xFFCDD8FF),
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  size: 18,
                                  color: Color(0xFF1A73E8),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "View Trip Details".tr,
                                  style: const TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 14,
                                    color: Color(0xFF1A73E8),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF1F3F5)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // ── Driver info row ──────────────────────────────
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                          child: Row(
                            children: [
                              // Photo + rating
                              GestureDetector(
                                onTap: driverdetailbottomsheet,
                                child: Column(
                                  children: [
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        image: DecorationImage(
                                          image: NetworkImage(
                                              driverDetail.profileImage ?? ''),
                                          fit: BoxFit.cover,
                                        ),
                                        color: const Color(0xFFF3F4F6),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.star_rounded,
                                            size: 13, color: Color(0xFFF59E0B)),
                                        const SizedBox(width: 3),
                                        Text(
                                          (driverDetail.rating ?? '0').toString(),
                                          style: const TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF374151),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 14),

                              // Name + car info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "${driverDetail.firstName ?? ''} ${driverDetail.lastName ?? ''}".trim(),
                                      style: const TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF111827),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      driverDetail.carName ?? 'Vehicle',
                                      style: const TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 13,
                                        color: Color(0xFF6B7280),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    // Vehicle number pill
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF1C1C2E),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        driverDetail.vehicleNumber ?? 'N/A',
                                        style: const TextStyle(
                                          fontFamily: AppFonts.fontFamily,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // ── Divider ──────────────────────────────────────
                        const Divider(height: 1, color: Color(0xFFF1F3F5)),

                        // ── Call + Chat action boxes ──────────────────────
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              // Call
                              Expanded(
                                child: InkWell(
                                  onTap: () => _makingPhoneCall(
                                      number:
                                          '$drivercountrycode$driverphonenumber'),
                                  borderRadius: const BorderRadius.only(
                                    bottomLeft: Radius.circular(16),
                                  ),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 14),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.call_rounded,
                                            size: 22,
                                            color: Color(0xFF1A73E8)),
                                        SizedBox(height: 5),
                                        Text(
                                          'Call',
                                          style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF1A73E8),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              // Vertical separator
                              const VerticalDivider(
                                  width: 1, color: Color(0xFFF1F3F5)),

                              // Chat
                              Expanded(
                                child: InkWell(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const ChatScreen()),
                                  ),
                                  borderRadius: const BorderRadius.only(
                                    bottomRight: Radius.circular(16),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.chat_bubble_outline_rounded,
                                            size: 22,
                                            color: Color(0xFF1A73E8)),
                                        const SizedBox(height: 5),
                                        Text(
                                          'Chat with $drivername',
                                          style: const TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF1A73E8),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
        ),

        body:
            // droppointstartscreen.isEmpty ? SizedBox() :
            Stack(
          children: [
            GoogleMap(
              initialCameraPosition:
                  CameraPosition(target: LatLng(livelat, livelong), zoom: 16),
              myLocationEnabled: true,
              tiltGesturesEnabled: true,
              compassEnabled: true,
              scrollGesturesEnabled: true,
              zoomGesturesEnabled: true,
              padding: EdgeInsets.only(
                top: 100,
                bottom: 460,
              ),
              onMapCreated: (controller) {
                controller.setMapStyle(themeForMap);
                _onMapCreated(controller);
              },
              markers: Set<Marker>.of(markers.values),
              polylines: Set<Polyline>.of(polylines.values),
            ),
            Positioned(
              left: 15,
              top: 60,
              child: InkWell(
                onTap: () {
                  Get.offAll(BottomNavBarScreen(
                    selectvihical: false,
                  ));
                },
                child: Container(
                  height: 46,
                  width: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Center(
                      child: Image(
                    image: AssetImage("assets/arrow-left.png"),
                    height: 24,
                  )),
                ),
              ),
            ),
          ],
        ),
      );
    }), // GetBuilder
    ); // PopScope
  }

  Widget _buildTipButton(BuildContext context, int amount) {
    bool isSelected = _selectedTipAmount == amount;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTipAmount = amount;
        });
      },
      child: Container(
        width: 44,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.blue[100]
              : Color(0xFF2A59FF).withOpacity(0.2),
          borderRadius: BorderRadius.circular(8.0),
          border: isSelected
              ? Border.all(color: Colors.blue[700]!, width: 1.5)
              : null,
        ),
        child: Text(
          '₹$amount',
          style: TextStyle(
            fontFamily: AppFonts.fontFamily,
            fontSize: 15.0,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.blue[700] : Colors.grey[700],
          ),
        ),
      ),
    );
  }
}
