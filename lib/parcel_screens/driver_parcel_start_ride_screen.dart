// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:poolpal/api_code/vihical_driver_detail_api_controller.dart';
import 'package:poolpal/api_code/vihical_ride_cancel.dart';
import 'package:poolpal/app_screen/driver_detail_screen.dart';
import 'package:poolpal/app_screen/map_screen.dart';
import 'package:poolpal/app_screen/my_ride_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/distance_tracking_widget.dart';
import 'package:poolpal/parcel_screens/parcel_home_screen.dart';
import '../chat_code/chat_screen.dart';
import '../common_code/common_flow_screen.dart';
import '../common_code/config.dart';
import 'dart:async';
import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'dart:ui' as ui;
import '../timer_screen.dart';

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

class DriverParcelStartrideScreen extends StatefulWidget {
  final double lat;
  final double long;
  final String? image;
  final List<PointLatLng> droppointstartscreen;
  final String? driver_id;
  final String? request_id;
  final bool timervarable;
  final String totaldrophour;
  final String totaldropmint;
  final String totaldropsecound;
  final String? drivername;
  final String? drivercountrycode;
  final String? driverphonenumber;
  const DriverParcelStartrideScreen(
      {super.key,
      required this.lat,
      required this.long,
      this.image,
      required this.droppointstartscreen,
      this.driver_id,
      this.request_id,
      required this.timervarable,
      required this.totaldrophour,
      required this.totaldropmint,
      required this.totaldropsecound,
      this.drivername,
      this.drivercountrycode,
      this.driverphonenumber});

  @override
  State<DriverParcelStartrideScreen> createState() =>
      _DriverParcelStartrideScreenState();
}

class _DriverParcelStartrideScreenState
    extends State<DriverParcelStartrideScreen> {
  // Start Ride Map And Poliline Code

  Map<MarkerId, Marker> markers = {};
  Map<PolylineId, Polyline> polylines = {};
  PolylinePoints polylinePoints = PolylinePoints();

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
      if (mounted) {
        setState(() {});
      }
    }
  }

  addPolyLine(List<LatLng> polylineCoordinates) {
    PolylineId id = const PolylineId("poly");
    Polyline polyline = Polyline(
      polylineId: id,
      color: theamcolor,
      points: polylineCoordinates,
      width: 3,
    );
    polylines[id] = polyline;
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

    socket.on('V_Driver_Location$DriverParcelStartrideScreen',
        (V_Driver_Location) {
      print("++++++ /V_Driver_Location111/ ++++ :---  $V_Driver_Location");
      print(
          "V_Driver_Location111 is of type: ${V_Driver_Location.runtimeType}");
      print("V_Driver_Location111 keys: ${V_Driver_Location.keys}");
      print(
          "+++++V_Driver_Location111 userid+++++: $DriverParcelStartrideScreen");
      print("++++driver_id hhhh111 +++++: $parcel_driver_id");
      print(
          "++++ooooooooooooooooooooooooo111 +++++: ${V_Driver_Location["driver_location"]["image"]}");
      print(
          "++++oooooooooooooooooooooooooimagenetwork111 +++++: $imagenetwork");

      if (parcel_driver_id == V_Driver_Location["d_id"].toString()) {
        print("SuccessFully111");

        if (droppointstartscreen.isEmpty) {
          print("ififififi");
          socket.emit('drop_location_list', {
            'c_id': parcel_useridgloable,
            'd_id': parcel_driver_id,
            'r_id': parcel_request_id,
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
          for (int a = 0; a < droppointstartscreen.length; a++) {
            _addMarker3("destination");
          }
          getDirections(
              lat1: PointLatLng(livelat, livelong),
              dropOffPoints: droppointstartscreen);
          print("==========:--- ${droppointstartscreen}");
          print("=====length=====:--- ${droppointstartscreen.length}");

          // Update zoom to fit new positions
          updateZoomOnLocationChange();
        }
      } else {
        print("UnSuccessFully111");
      }
    });

    socket.on('drop_location$parcel_useridgloable', (drop_location) {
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

      getDirections(
          lat1: PointLatLng(livelat, livelong),
          dropOffPoints: droppointstartscreen);

      // Update zoom to fit new positions
      updateZoomOnLocationChange();
      print("==========:--- ${droppointstartscreen}");
      print("=====length=====:--- ${droppointstartscreen.length}");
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
    // TODO: implement initState

    socketConnect();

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

    Timer(const Duration(seconds: 3), () {
      print("TIMER TIMER TIMER");
      setState(() {
        updatemarker(LatLng(livelat, livelong), "origin", imagenetwork);
        for (int a = 0; a < droppointstartscreen.length; a++) {
          _addMarker3("destination");
        }
        getDirections(
            lat1: PointLatLng(livelat, livelong),
            dropOffPoints: droppointstartscreen);

        // Update zoom to fit new positions
        updateZoomOnLocationChange();
      });
    });

    print("================(${imagenetwork})");
    print("================1(${livelat})");
    print("================2(${livelong})");
    super.initState();
  }

  @override
  void dispose() {
    // Clean up socket listeners to prevent setState() on disposed widget
    socket.off('V_Driver_Location$parcel_useridgloable');
    socket.off('drop_location$parcel_useridgloable');
    super.dispose();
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
      Fluttertoast.showToast(msg: "Please allow calls Permission");
      await openAppSettings();
    } else {
      Fluttertoast.showToast(msg: "Please allow calls Permission");
      await openAppSettings();
    }
  }

  ColorNotifier notifier = ColorNotifier();
  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    //  onWillPop: () {
    //     return Future(() => false);
    //   },
    return GetBuilder<VihicalDriverDetailApiController>(
        builder: (vihicalDriverDetailApiController) {
      final detailModel =
          vihicalDriverDetailApiController.vihicalDriverDetailModel;
      final driverDetail = detailModel?.acceptedDDetail;

      if (detailModel == null || driverDetail == null) {
        return Scaffold(
          body: Center(
              child: CircularProgressIndicator(
            color: theamcolor,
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
                      gradient: LinearGradient(
                        colors: [
                          theamcolor.withOpacity(0.05),
                          theamcolor.withOpacity(0.02),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theamcolor.withOpacity(0.2),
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
                                color: theamcolor,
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
                            commonbottomsheetcancelflow(context: context);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(
                                color: theamcolor.withOpacity(0.3),
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 18,
                                  color: theamcolor,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "View Trip Details".tr,
                                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                    fontSize: 14,
                                    color: theamcolor,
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
                    height: 220,
                    decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10)),
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        children: [
                          ListTile(
                            isThreeLine: true,
                            contentPadding: EdgeInsets.zero,
                            title: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "${driverDetail.vehicleNumber ?? 'N/A'}",
                                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: notifier.textColor),
                                ),
                                const SizedBox(
                                  height: 5,
                                ),
                                Text("${driverDetail.carName ?? 'Vehicle'}",
                                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                        color: Colors.grey)),
                                const SizedBox(
                                  height: 8,
                                ),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    "${driverDetail.firstName ?? ''} ${driverDetail.lastName ?? ''}",
                                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                        fontSize: 15, color: Colors.grey)),
                                Text(
                                    "Our partner will speak in ${driverDetail.language ?? 'English'}",
                                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                        fontSize: 15, color: Colors.grey)),
                              ],
                            ),
                            trailing: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                InkWell(
                                  onTap: () {
                                    print(
                                        "jhdgsfhjsvfhjfvhjkafvjahkfvjhkfvjkhfbvjuvaeswj");
                                    print("*****:(:-- ${prefrence}");
                                    print("*****:(:-- ${prefrence.length}");
                                    driverdetailbottomsheet();
                                  },
                                  child: Container(
                                    height: 60,
                                    width: 60,
                                    decoration: BoxDecoration(
                                        // shape: BoxShape.circle,
                                        borderRadius: BorderRadius.circular(8),
                                        image: DecorationImage(
                                            image: NetworkImage(
                                                Config.fullImageUrl(driverDetail.profileImage ?? '')),
                                            fit: BoxFit.cover)),
                                    // child: Image(image: NetworkImage("https://i.pinimg.com/originals/a3/fc/98/a3fc98cd46931905114589e2e8abdc49.jpg"))
                                  ),
                                ),
                                Positioned(
                                  bottom: -15,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    height: 25,
                                    width: 40,
                                    decoration: BoxDecoration(
                                        color: Colors.white,
                                        border: Border.all(
                                            color:
                                                Colors.grey.withOpacity(0.2)),
                                        borderRadius:
                                            BorderRadius.circular(15)),
                                    child: Center(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          SvgPicture.asset(
                                            "assets/svgpicture/star-fill.svg",
                                            height: 15,
                                            color: Colors.black,
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                top: 3, left: 6),
                                            child: Text(
                                                "${driverDetail.rating ?? '0'}"),
                                          ),

                                          // const Icon(Icons.star,color: Colors.yellow,size: 15,)
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              ],
                            ),
                          ),
                          const SizedBox(
                            height: 20,
                          ),
                          Row(
                            children: [
                              InkWell(
                                onTap: () {
                                  setState(() {
                                    _makingPhoneCall(
                                        number:
                                            "${drivercountrycode}${driverphonenumber}");
                                  });
                                },
                                child: Container(
                                  height: 45,
                                  width: 45,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      // color: Color(0xFFEEEEEE),
                                      color: theamcolor.withOpacity(0.1)
                                      // border: Border.all(color: Colors.grey)
                                      ),
                                  child: Center(
                                    child: Icon(
                                      Icons.call,
                                      color: theamcolor,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(
                                width: 10,
                              ),
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const ChatScreen(),
                                        ));
                                  },
                                  child: Container(
                                    height: 45,
                                    decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(30),
                                        // color: Color(0xFFEEEEEE),
                                        color: theamcolor.withOpacity(0.1)
                                        // border: Border.all(
                                        //   color: Colors.grey,
                                        // )
                                        ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        const SizedBox(
                                          width: 10,
                                        ),
                                        Icon(
                                          Icons.message,
                                          color: theamcolor,
                                          size: 20,
                                        ),
                                        const SizedBox(
                                          width: 10,
                                        ),
                                        Text(
                                          "Message ${drivername}",
                                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                                              color: theamcolor),
                                        )
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            ],
                          ),
                        ],
                      ),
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
                    // selectvihical: false,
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
    });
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
