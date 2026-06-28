// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:lottie/lottie.dart' as lottie;
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:url_launcher/url_launcher.dart';
import 'package:poolpal/api_code/cancel_rason_request_api_controller.dart';
import 'package:poolpal/api_code/coupon_payment_api_contoller.dart';
import 'package:poolpal/api_code/vihical_ride_cancel.dart';
import 'package:poolpal/api_code_goods/parcel_add_vehical_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_calculate_api_controller.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/map_screen.dart';
import 'package:poolpal/app_screen/my_ride_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/chat_code/chat_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/ride_tracking_widget.dart';
import 'package:poolpal/parcel_screens/parcel_home_screen.dart';
import '../api_code/add_vehical_api_controller.dart';
import '../api_code/driver_detail_api.dart';
import '../api_code/vihical_driver_detail_api_controller.dart';
import '../common_code/common_flow_screen.dart';
import '../common_code/config.dart';
import '../timer_screen.dart';
import 'dart:async';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:ui' as ui;
import '../common_code/colore_screen.dart';

class ParcelDriverDetailScreen extends StatefulWidget {
  // final String d_id;
  // final String request_id;
  final double lat;
  final double long;
  // const DriverDetailScreen({super.key, required this.d_id, required this.request_id, required this.lat, required this.long});
  const ParcelDriverDetailScreen(
      {super.key, required this.lat, required this.long});

  @override
  State<ParcelDriverDetailScreen> createState() =>
      _ParcelDriverDetailScreenState();
}

class _ParcelDriverDetailScreenState extends State<ParcelDriverDetailScreen> {
  GlobalDriverAcceptClass globalDriverAcceptClass =
      Get.put(GlobalDriverAcceptClass());

  Map<MarkerId, Marker> markers = {};
  Map<PolylineId, Polyline> polylines = {};
  PolylinePoints polylinePoints = PolylinePoints();

  bool expandMore = true;
  int? _selectedTipAmount;

  CancelRasonRequestApiController cancelRasonRequestApiController =
      Get.put(CancelRasonRequestApiController());
  VihicalCancelRideApiController vihicalCancelRideApiController =
      Get.put(VihicalCancelRideApiController());
  // cancelRasonRequestApiController.cancelreasonApi(context);
  String cancel_id = "";
  bool switchValue = false;
  int payment = 0;
  String selectedOption = "";
  String selectBoring = "";

  PaymentGetApiController paymentGetApiController = Get.find();

  void _onMapCreated(GoogleMapController controller) async {}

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
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      color: Colors.white,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "${picktitle == "" ? addresspickup : picktitle}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.roboto(
                            color: Colors.black,
                            fontSize: 18,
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

  updatemarker(LatLng position, String id, String imageUrl) async {
    print("1111111111111111111");
    final Uint8List markIcon = await getNetworkImage(imageUrl);
    MarkerId markerId = MarkerId(id);
    Marker marker = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(markIcon),
      position: position,
    );
    print("2222222222222222222");
    markers[markerId] = marker;

    if (markers.containsKey(markerId)) {
      final Marker oldMarker = markers[markerId]!;
      print("3333333333333333333");
      // Create a new marker with the updated position, keeping other properties same
      final Marker updatedMarker = oldMarker.copyWith(
        positionParam: position, // Update the marker's position
      );

      // setState(() {

      markers[markerId] = updatedMarker;
      if (mounted) {
        setState(() {});
      }
      // update();
      print("4444444444444444444");
      // });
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
      {required PointLatLng lat1, required PointLatLng lat2}) async {
    List<LatLng> polylineCoordinates = [];
    List<PointLatLng> allPoints = [lat1, lat2];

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

  // late IO.Socket socket;
  socketConnect() async {
    setState(() {});
    // socket = IO.io(Config.imageurl,<String,dynamic>{
    //   'autoConnect': false,
    //   'transports': ['websocket'],
    // });
    socket.connect();

    // socket.onConnect((_) {
    //   print('Connected');
    //   socket.emit('message', 'Hello from Flutter');
    // });

    _connectSocket();
  }

  _connectSocket() async {
    setState(() {});
    // Clear stacked listeners before re-adding
    socket.off('connect');
    socket.off('disconnect');
    socket.off('connect_error');
    socket.onConnect(
        (data) => print('[socket] Connection established Connected driverdetail'));
    socket.onConnectError((data) => print('[socket] Connect Error driverdetail: $data'));
    socket.onDisconnect(
        (data) => print('[socket] Socket.IO server disconnected driverdetail'));

    _addMarker(LatLng(widget.lat, widget.long), "origin",
        BitmapDescriptor.defaultMarker);

    print("999999:-- ${parcel_useridgloable}");

    // socket.on('test_Driver_Location$useridgloable', (test_Driver_Location) {
    //   print("++++++ /test_Driver_Location/ ++++ :---  $test_Driver_Location");
    // });
    socket.on('V_Driver_Location$parcel_useridgloable', (V_Driver_Location) {
      print("++++++ /V_Driver_Location111/ ++++ :---  $V_Driver_Location");
      print(
          "V_Driver_Location111 is of type: ${V_Driver_Location.runtimeType}");
      print("V_Driver_Location111 keys: ${V_Driver_Location.keys}");
      print("+++++V_Driver_Location111 userid+++++: $parcel_useridgloable");
      print("++++driver_id hhhh111 +++++: $parcel_driver_id");
      print(
          "++++ooooooooooooooooooooooooo111 +++++: ${V_Driver_Location["driver_location"]["image"]}");
      imagenetwork =
          Config.fullImageUrl(V_Driver_Location["driver_location"]["image"]);
      print(
          "++++oooooooooooooooooooooooooimagenetwork111 +++++: $imagenetwork");

      if (parcel_driver_id == V_Driver_Location["d_id"].toString()) {
        print("SuccessFully111");

        livelat =
            double.parse(V_Driver_Location["driver_location"]["latitude"]);
        livelong =
            double.parse(V_Driver_Location["driver_location"]["longitude"]);

        print("****livelat****:-- ${livelat}");
        print("****livelong****:-- ${livelong}");

        _addMarker(LatLng(widget.lat, widget.long), "origin",
            BitmapDescriptor.defaultMarker);

        updatemarker(LatLng(livelat, livelong), "destination", imagenetwork);

        getDirections(
            lat1: PointLatLng(livelat, livelong),
            lat2: PointLatLng(widget.lat, widget.long));
      } else {
        print("111111:- (${parcel_driver_id})");
        print("222222:- (${V_Driver_Location["d_id"]})");
        print("UnSuccessFully111");
      }
    });

    socket.on('Vehicle_D_IAmHere', (Vehicle_D_IAmHere) {
      print("++++++ /Vehicle_D_IAmHere/ ++++ :---  $Vehicle_D_IAmHere");
      print("Vehicle_D_IAmHere is of type: ${Vehicle_D_IAmHere.runtimeType}");
      print("Vehicle_D_IAmHere keys: ${Vehicle_D_IAmHere.keys}");
      print("Vehicle_D_IAmHere id: ${Vehicle_D_IAmHere["c_id"]}");
      print("userid: $parcel_useridgloable");
      parcelTot_time = Vehicle_D_IAmHere["pickuptime"].toString();
      parcel_extratime = Vehicle_D_IAmHere["pickuptime"].toString();
      parcelTot_secound = "0";
      print("Vehicle_D_IAmHere_pickuptime: ${Vehicle_D_IAmHere["pickuptime"]}");
      print("Vehicle_D_IAmHere_pickuptime tot_time: ${parcelTot_time}");
      print("Vehicle_D_IAmHere_pickuptime tot_time: ${parcel_extratime}");

      if (Vehicle_D_IAmHere["c_id"] == parcel_useridgloable.toString()) {
        print("Done Done");
        driveridloader == false;
        globalDriverAcceptClass.driverdetailfunction(
            lat: widget.lat,
            long: widget.long,
            d_id: Vehicle_D_IAmHere["uid"].toString(),
            request_id: Vehicle_D_IAmHere["request_id"].toString(),
            context: context,
            skipGetBack: true);
        // Navigator.push(context, MaterialPageRoute(builder: (context) => DriverDetailScreen(d_id: Vehicle_D_IAmHere["uid"].toString(), request_id: Vehicle_D_IAmHere["request_id"].toString(), lat: widget.latpic, long: widget.longpic),));
      } else {
        print("Not Done");
      }
    });

    socket.on('Vehicle_Accept_Cancel${parcel_useridgloable}',
        (Vehicle_Accept_Cancel) {
      print("++++++ /Vehicle_Accept_Cancel/ ++++ :---  $Vehicle_Accept_Cancel");
      print(
          "++++++ /request_id accpt/ ++++ :---  ${parcel_request_id.toString()}");
      print(
          "++++++ /request_id new/ ++++ :---  ${Vehicle_Accept_Cancel["request_id"].toString()}");

      // if(request_id.toString() == Vehicle_Accept_Cancel["request_id"].toString()){
      Get.offAll(BottomNavBarScreen(
        // selectvihical: false,
      ));
      // }else{
      //   print(">>>>>OOOOOOPPPPPP<<<<<<<:::");
      // }
    });
  }

  ParcelCalculateApiController vihicalCalculateController =
      Get.put(ParcelCalculateApiController());
  ParcelAddVehicalCalculateController addVihicalCalculateController =
      Get.put(ParcelAddVehicalCalculateController());
  VihicalDriverDetailApiController vihicalDriverDetailApiController =
      Get.put(VihicalDriverDetailApiController());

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
    setState(() {});
    // livelat = 21.2420;
    // livelong = 72.8753;
    Timer(const Duration(seconds: 2), () {
      print("22222222222222222222222222 TIMER");
      setState(() {
        mapThemeStyle(context: context);
        _addMarker(LatLng(widget.lat, widget.long), "origin",
                BitmapDescriptor.defaultMarker)
            .then(
          (value) {
            print(
                "vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv111222");
          },
        );
        updatemarker(LatLng(livelat, livelong), "destination", imagenetwork);
        getDirections(
            lat1: PointLatLng(livelat, livelong),
            lat2: PointLatLng(widget.lat, widget.long));
      });
    });
    Timer(const Duration(seconds: 3), () {
      print("333333333333333333333333333 TIMER");
      setState(() {
        updatemarker(LatLng(livelat, livelong), "destination", imagenetwork);
        getDirections(
            lat1: PointLatLng(livelat, livelong),
            lat2: PointLatLng(widget.lat, widget.long));
      });
    });

    // mapThemeStyle(context: context);
    // _addMarker(LatLng(widget.lat, widget.long), "origin", BitmapDescriptor.defaultMarker).then((value) {
    //   print("vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv111222");
    // },);

    socketConnect();

    parcel_otpstatus = false;
    print("000000000000:-- ${widget.lat}");
    print("000000000000:-- ${widget.long}");
    print("000000livelat000000:-- ${livelat}");
    print("00000072.8753000000:-- ${livelong}");
    print("wwwwww:-- ${parcelTot_secound}");

    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    // Clean up socket listeners to prevent setState() on disposed widget
    socket.off('V_Driver_Location$parcel_useridgloable');
    socket.off('Vehicle_D_IAmHere');
    socket.off('Vehicle_Accept_Cancel${parcel_useridgloable}');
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
    return Scaffold(
      body: GetBuilder<VihicalDriverDetailApiController>(
        builder: (vihicalDriverDetailApiController) {
          final price = vihicalDriverDetailApiController
                  .vihicalDriverDetailModel!.acceptedDDetail!.price ??
              0.0;
          final tipPrice = vihicalDriverDetailApiController
                  .vihicalDriverDetailModel!.acceptedDDetail!.tipPrice ??
              0.0;

          return Container(
            height: Get.height,
            width: Get.width,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(15), topRight: Radius.circular(15)),
            ),
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                      target: LatLng(widget.lat, widget.long), zoom: 15),
                  myLocationEnabled: true,
                  tiltGesturesEnabled: true,
                  compassEnabled: true,
                  scrollGesturesEnabled: true,
                  zoomGesturesEnabled: true,
                  onMapCreated: (controller) {
                    controller.setMapStyle(themeForMap);
                    _onMapCreated(controller);
                  },
                  markers: Set<Marker>.of(markers.values),
                  polylines: Set<Polyline>.of(polylines.values),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 15, top: 60),
                  child: InkWell(
                    onTap: () {
                      Get.offAll(BottomNavBarScreen(
                        // selectvihical: false,
                      ));
                    },
                    child: Container(
                      height: 30,
                      width: 30,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                          child: Image(
                        image: AssetImage("assets/arrow-left.png"),
                        height: 20,
                      )),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  child: Container(
                    height: 400,
                    width: Get.width,
                    decoration: BoxDecoration(
                      color: notifier.containercolore,
                      borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(15),
                          topRight: Radius.circular(15)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 15, right: 15),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(
                              height: 10,
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  height: 5,
                                  width: 50,
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withOpacity(0.4),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(
                              height: 10,
                            ),
                            Row(
                              children: [
                                if (vihicalDriverDetailApiController
                                        .vihicalDriverDetailModel!
                                        .acceptedDDetail!
                                        .status ==
                                    "1")
                                  Text(
                                    "Partner on the way".tr,
                                    style: GoogleFonts.roboto(
                                        color: notifier.textColor,
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.w800),
                                  )
                                else if (vihicalDriverDetailApiController
                                        .vihicalDriverDetailModel!
                                        .acceptedDDetail!
                                        .status ==
                                    "2")
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Captain has arrived".tr,
                                        style: GoogleFonts.roboto(
                                            color: notifier.textColor,
                                            fontSize: 18),
                                      ),
                                      extraststus == ""
                                          ? Text(
                                              "Free wait time of ${parcel_extratime} mins has started.",
                                              style: GoogleFonts.roboto(
                                                  color: notifier.textColor,
                                                  fontSize: 12),
                                            )
                                          : Text(
                                              extraststus,
                                              style: GoogleFonts.roboto(
                                                  color: notifier.textColor,
                                                  fontSize: 12),
                                            ),

                                      // isloading22  ?
                                      // Text(extraststus,style: const GoogleFonts.roboto(color: Colors.black,fontSize: 12),)
                                      //     :
                                      // Text("Free wait time of $tot_time mins has started.",style: const GoogleFonts.roboto(color: Colors.black,fontSize: 12),)
                                    ],
                                  )
                                else if (vihicalDriverDetailApiController
                                        .vihicalDriverDetailModel!
                                        .acceptedDDetail!
                                        .status ==
                                    "3")
                                  Text(
                                    "Heading to the destination".tr,
                                    style: GoogleFonts.roboto(
                                        color: notifier.textColor,
                                        fontSize: 18),
                                  ),

                                // switch (r) {
                                // case 0:
                                // // do something
                                // break;
                                // case myPI:
                                // // do something else
                                // break;
                                // }

                                const Spacer(),

                                // TimerScreen(hours: int.parse(tot_hour),minutes: int.parse(tot_time)-1),
                                TimerScreen(
                                  hours: int.parse(parcelTot_hour),
                                  minutes: int.parse(parcelTot_time),
                                  secound: int.parse(parcelTot_secound),
                                  bookingType: vihicalDriverDetailApiController
                                          .vihicalDriverDetailModel!
                                          .acceptedDDetail!
                                          .bookingType ??
                                      '',
                                ),
                                // Center(
                                //   child: Container(
                                //     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                //     decoration: BoxDecoration(
                                //       borderRadius: BorderRadius.circular(20),
                                //       border: Border.all(color:  isloading  ? Colors.green : theamcolore), // Dynamic border width
                                //       color: theamcolore.withOpacity(0.1),
                                //     ),
                                //     child: Text(
                                //       _formatTime(_remainingTime),
                                //       style: GoogleFonts.roboto(
                                //         fontSize: 18,
                                //         fontWeight: FontWeight.bold,
                                //         color: isloading  ? Colors.green : theamcolore,
                                //       ),
                                //     ),
                                //   ),
                                // ),
                              ],
                            ),

                            SizedBox(
                              height: 6,
                            ),
                            RideTrackingWidget(
                              customerId: vihicalDriverDetailApiController
                                      .vihicalDriverDetailModel!
                                      .acceptedDDetail!
                                      .cId ??
                                  '',
                              driverId: vihicalDriverDetailApiController
                                      .vihicalDriverDetailModel!
                                      .acceptedDDetail!
                                      .dId ??
                                  '',
                              rideId: vihicalDriverDetailApiController
                                  .vihicalDriverDetailModel!.acceptedDDetail!.id
                                  .toString(),
                            ),

                            SizedBox(
                              height: 6,
                            ),

                            // Text(
                            //   "Nearby 500 m".tr,
                            //   style:
                            //       GoogleFonts.roboto(color: notifier.textColor),
                            // ),
                            Row(
                              children: [
                                Text(
                                  "Start your order with PIN".tr,
                                  style: GoogleFonts.roboto(
                                      color: notifier.textColor),
                                ),
                                // Text("${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.otp}"),
                                const Spacer(),

                                for (int i = 0; i < 4; i++)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 4.0),
                                    child: Container(
                                      height: 35,
                                      width: 30,
                                      decoration: BoxDecoration(
                                        border: Border.all(color: Colors.blue),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Center(
                                          child: Text(
                                        vihicalDriverDetailApiController
                                            .vihicalDriverDetailModel!
                                            .acceptedDDetail!
                                            .otp![i],
                                        style: GoogleFonts.roboto(
                                          fontSize: 16,
                                          color: notifier.textColor,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      )),
                                    ),
                                  )
                              ],
                            ),
                            const SizedBox(
                              height: 10,
                            ),
                            Container(
                              decoration: BoxDecoration(
                                  color: Colors.grey.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10)),
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Column(
                                  children: [
                                    ListTile(
                                      isThreeLine: true,
                                      contentPadding: EdgeInsets.zero,
                                      title: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.vehicleNumber}",
                                            style: GoogleFonts.roboto(
                                                fontSize: 18,
                                                color: notifier.textColor),
                                          ),
                                          const SizedBox(
                                            height: 5,
                                          ),
                                          Text(
                                              "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.carName}",
                                              style: GoogleFonts.roboto(
                                                  fontSize: 15,
                                                  color: Colors.grey)),
                                          const SizedBox(
                                            height: 8,
                                          ),
                                        ],
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                              "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.firstName} ${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.lastName}",
                                              style: GoogleFonts.roboto(
                                                  fontSize: 15,
                                                  color: Colors.grey)),
                                          Text(
                                              "Our partner will speak in ${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.language}",
                                              style: GoogleFonts.roboto(
                                                  fontSize: 15,
                                                  color: Colors.grey)),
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
                                              print(
                                                  "*****:(:-- ${prefrence.length}");
                                              driverdetailbottomsheet();
                                            },
                                            child: Container(
                                              height: 60,
                                              width: 60,
                                              decoration: BoxDecoration(
                                                  // shape: BoxShape.circle,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  image: DecorationImage(
                                                      image: NetworkImage(
                                                          Config.fullImageUrl(vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.profileImage)),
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
                                                      color: Colors.grey
                                                          .withOpacity(0.2)),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          15)),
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
                                                      padding:
                                                          const EdgeInsets.only(
                                                              top: 3, left: 6),
                                                      child: Text(
                                                          "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.rating}"),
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
                                                      "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.primaryCcode}${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.primaryPhoneNo}");
                                            });
                                          },
                                          child: Container(
                                            height: 45,
                                            width: 45,
                                            decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                // color: Color(0xFFEEEEEE),
                                                color: theamcolor
                                                    .withOpacity(0.1)),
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
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  // color: Color(0xFFEEEEEE),
                                                  color: theamcolor
                                                      .withOpacity(0.1)),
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
                                                    "Message ${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.firstName} ${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.lastName}",
                                                    style: GoogleFonts.roboto(
                                                        color: theamcolor),
                                                  )
                                                ],
                                              ),
                                            ),
                                          ),
                                        )
                                      ],
                                    ),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(
                              height: 10,
                            ),
                            // ListTile(
                            //   contentPadding: EdgeInsets.zero,
                            //   title: Text(
                            //     "Pickup From".tr,
                            //     style: GoogleFonts.roboto(color: notifier.textColor),
                            //   ),
                            //   subtitle: Text(
                            //     picktitle == "" ? addresspickup : picktitle,
                            //     style: GoogleFonts.roboto(color: notifier.textColor),
                            //   ),
                            //   // subtitle: Text("31"),
                            //   trailing: InkWell(
                            //     onTap: () {
                            //       commonbottomsheetcancelflow(context: context);
                            //       // commonbottomsheetrequestsend(context: context);
                            //     },
                            //     child: Container(
                            //       height: 40,
                            //       width: 100,
                            //       decoration: BoxDecoration(
                            //         border: Border.all(
                            //             color: Colors.grey.withOpacity(0.4)),
                            //         borderRadius: BorderRadius.circular(30),
                            //       ),
                            //       child: Center(
                            //         child: Text(
                            //           "Trip Details".tr,
                            //           style:
                            //               GoogleFonts.roboto(color: notifier.textColor),
                            //         ),
                            //       ),
                            //     ),
                            //   ),
                            // )

                            InkWell(
                              onTap: () {
                                setState(() {
                                  expandMore =
                                      !expandMore; // toggle between true/false
                                });
                              },
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Trip Details",
                                    style: GoogleFonts.roboto(
                                        color: notifier.textColor,
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.w800),
                                  ),
                                  Icon(Icons.expand_more)
                                ],
                              ),
                            ),
                            if (expandMore == true)
                              Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(0),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          flex: 1,
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                                top: 16, bottom: 20, left: 0),
                                            child: Column(
                                              children: [
                                                Container(
                                                  height: 15,
                                                  width: 15,
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                        color: Colors.green,
                                                        width: 4),
                                                  ),
                                                ),
                                                const SizedBox(
                                                  height: 4,
                                                ),
                                                Container(
                                                  height: 10,
                                                  width: 3,
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey
                                                        .withOpacity(0.4),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                  ),
                                                ),
                                                const SizedBox(
                                                  height: 4,
                                                ),
                                                Container(
                                                  height: 10,
                                                  width: 3,
                                                  decoration: BoxDecoration(
                                                      color: Colors.grey
                                                          .withOpacity(0.4),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10)),
                                                ),
                                                const SizedBox(
                                                  height: 4,
                                                ),
                                                textfieldlist.isNotEmpty
                                                    ? const SizedBox()
                                                    : Container(
                                                        height: 10,
                                                        width: 3,
                                                        decoration: BoxDecoration(
                                                            color: Colors.grey
                                                                .withOpacity(
                                                                    0.4),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        10)),
                                                      ),
                                                const SizedBox(
                                                  height: 4,
                                                ),
                                                Container(
                                                  height: 15,
                                                  width: 15,
                                                  decoration: BoxDecoration(
                                                      color: Colors.white,
                                                      shape: BoxShape.circle,
                                                      border: Border.all(
                                                          color: Colors.red,
                                                          width: 4)),
                                                ),
                                                const SizedBox(
                                                  height: 4,
                                                ),
                                                textfieldlist.isEmpty
                                                    ? const SizedBox()
                                                    : Container(
                                                        height: 10,
                                                        width: 3,
                                                        decoration: BoxDecoration(
                                                            color: Colors.grey
                                                                .withOpacity(
                                                                    0.4),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        10)),
                                                      ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          flex: 12,
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                                right: 10),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.start,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Transform.translate(
                                                  offset: picktitle == ""
                                                      ? const Offset(0, 0)
                                                      : const Offset(0, -10),
                                                  child: ListTile(
                                                    // isThreeLine: true,
                                                    contentPadding:
                                                        EdgeInsets.zero,
                                                    title: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          "Pickup from",
                                                          style: GoogleFonts
                                                              .roboto(
                                                                  color: notifier
                                                                      .textColor,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600),
                                                        ),
                                                        Text(
                                                          "${picktitle == "" ? addresspickup : picktitle}",
                                                          style: GoogleFonts
                                                              .roboto(
                                                                  color: notifier
                                                                      .textColor,
                                                                  fontSize: 13),
                                                        ),
                                                      ],
                                                    ),
                                                    subtitle: Text(
                                                      picksubtitle,
                                                      style: GoogleFonts.roboto(
                                                          color: Colors.grey),
                                                      maxLines: 1,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(
                                                  height: 5,
                                                ),
                                                Transform.translate(
                                                  offset: const Offset(0, -30),
                                                  child: ListTile(
                                                    // isThreeLine: true,
                                                    contentPadding:
                                                        EdgeInsets.zero,
                                                    title: Text(
                                                      // droptitle,
                                                      'Drop to',
                                                      style: GoogleFonts.roboto(
                                                          color: notifier
                                                              .textColor,
                                                          fontWeight:
                                                              FontWeight.w600),
                                                    ),
                                                    subtitle: Text(
                                                      dropsubtitle,
                                                      style: GoogleFonts.roboto(
                                                          color: Colors.grey),
                                                      maxLines: 1,
                                                    ),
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
                                    height: 20,
                                  ),
                                  textfieldlist.isEmpty
                                      ? const SizedBox()
                                      : Transform.translate(
                                          offset: const Offset(0, -40),
                                          child: ListView.builder(
                                            physics:
                                                const NeverScrollableScrollPhysics(),
                                            padding: EdgeInsets.zero,
                                            shrinkWrap: true,
                                            itemCount: textfieldlist.length,
                                            itemBuilder: (context, index) {
                                              return Row(
                                                children: [
                                                  Expanded(
                                                    flex: 1,
                                                    child: ListView.builder(
                                                      padding: EdgeInsets.zero,
                                                      clipBehavior: Clip.none,
                                                      shrinkWrap: true,
                                                      itemCount: 1,
                                                      itemBuilder:
                                                          (context, index) {
                                                        return Transform
                                                            .translate(
                                                          offset: const Offset(
                                                              -5, -25),
                                                          child: Column(
                                                            children: [
                                                              // const SizedBox(height: 4,),
                                                              Container(
                                                                height: 10,
                                                                width: 3,
                                                                decoration:
                                                                    BoxDecoration(
                                                                  color: Colors
                                                                      .grey
                                                                      .withOpacity(
                                                                          0.4),
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              10),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                height: 4,
                                                              ),
                                                              Container(
                                                                height: 10,
                                                                width: 3,
                                                                decoration:
                                                                    BoxDecoration(
                                                                  color: Colors
                                                                      .grey
                                                                      .withOpacity(
                                                                          0.4),
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              10),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                height: 4,
                                                              ),
                                                              Container(
                                                                height: 15,
                                                                width: 15,
                                                                decoration: BoxDecoration(
                                                                    color: Colors
                                                                        .white,
                                                                    shape: BoxShape
                                                                        .circle,
                                                                    border: Border.all(
                                                                        color: Colors
                                                                            .red,
                                                                        width:
                                                                            4)),
                                                              ),
                                                              const SizedBox(
                                                                height: 4,
                                                              ),
                                                              Container(
                                                                height: 10,
                                                                width: 3,
                                                                decoration: BoxDecoration(
                                                                    color: Colors
                                                                        .grey
                                                                        .withOpacity(
                                                                            0.4),
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                            10)),
                                                              ),
                                                            ],
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                  Expanded(
                                                    flex: 9,
                                                    child: Transform.translate(
                                                      offset:
                                                          const Offset(0, -15),
                                                      child: Column(
                                                        children: [
                                                          // Transform.translate(
                                                          //   offset: const Offset(0, -7),
                                                          //   child: Text("${droptitlelist[index]["title"]}"),
                                                          // ),
                                                          // const SizedBox(height: 5,),
                                                          ListTile(
                                                            // isThreeLine: true,
                                                            contentPadding:
                                                                EdgeInsets.zero,
                                                            title: Text(
                                                              "${droptitlelist[index]["title"]}",
                                                              style: GoogleFonts.roboto(
                                                                  color: notifier
                                                                      .textColor),
                                                            ),
                                                            subtitle: Text(
                                                              "${droptitlelist[index]["subt"]}",
                                                              style: GoogleFonts
                                                                  .roboto(
                                                                      color: Colors
                                                                          .grey),
                                                              maxLines: 1,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),
                                        ),
                                  driveridloader == true
                                      ? Transform.translate(
                                          offset: const Offset(0, -40),
                                          child: ListView.builder(
                                            physics:
                                                const NeverScrollableScrollPhysics(),
                                            padding: EdgeInsets.zero,
                                            shrinkWrap: true,
                                            itemCount: droptitlelist.length,
                                            itemBuilder: (context, index) {
                                              return Row(
                                                children: [
                                                  Expanded(
                                                    flex: 1,
                                                    child: ListView.builder(
                                                      padding: EdgeInsets.zero,
                                                      clipBehavior: Clip.none,
                                                      shrinkWrap: true,
                                                      itemCount: 1,
                                                      itemBuilder:
                                                          (context, index) {
                                                        return Transform
                                                            .translate(
                                                          offset: const Offset(
                                                              -5, -25),
                                                          child: Column(
                                                            children: [
                                                              // const SizedBox(height: 4,),
                                                              Container(
                                                                height: 10,
                                                                width: 3,
                                                                decoration:
                                                                    BoxDecoration(
                                                                  color: Colors
                                                                      .grey
                                                                      .withOpacity(
                                                                          0.4),
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              10),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                height: 4,
                                                              ),
                                                              Container(
                                                                height: 10,
                                                                width: 3,
                                                                decoration:
                                                                    BoxDecoration(
                                                                  color: Colors
                                                                      .grey
                                                                      .withOpacity(
                                                                          0.4),
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              10),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                height: 4,
                                                              ),
                                                              Container(
                                                                height: 15,
                                                                width: 15,
                                                                decoration: BoxDecoration(
                                                                    color: Colors
                                                                        .white,
                                                                    shape: BoxShape
                                                                        .circle,
                                                                    border: Border.all(
                                                                        color: Colors
                                                                            .red,
                                                                        width:
                                                                            4)),
                                                              ),
                                                              const SizedBox(
                                                                height: 4,
                                                              ),
                                                              Container(
                                                                height: 10,
                                                                width: 3,
                                                                decoration: BoxDecoration(
                                                                    color: Colors
                                                                        .grey
                                                                        .withOpacity(
                                                                            0.4),
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                            10)),
                                                              ),
                                                            ],
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                  Expanded(
                                                    flex: 9,
                                                    child: Transform.translate(
                                                      offset:
                                                          const Offset(0, -15),
                                                      child: Column(
                                                        children: [
                                                          // Transform.translate(
                                                          //   offset: const Offset(0, -7),
                                                          //   child: Text("${droptitlelist[index]["title"]}"),
                                                          // ),
                                                          // const SizedBox(height: 5,),
                                                          ListTile(
                                                            // isThreeLine: true,
                                                            contentPadding:
                                                                EdgeInsets.zero,
                                                            title: Text(
                                                              "${droptitlelist[index]["title"]}",
                                                              style: GoogleFonts.roboto(
                                                                  color: notifier
                                                                      .textColor),
                                                            ),
                                                            subtitle: Text(
                                                              "${droptitlelist[index]["subt"]}",
                                                              style: GoogleFonts
                                                                  .roboto(
                                                                      color: Colors
                                                                          .grey),
                                                              maxLines: 1,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),
                                        )
                                      : SizedBox(),
                                ],
                              ),
                            if (expandMore != true)
                              SizedBox(
                                height: 16,
                              ),
                            Container(
                              padding: const EdgeInsets.all(16.0),
                              decoration: BoxDecoration(
                                color: Color(0xFFF9F9F9),
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Payment',
                                    style: GoogleFonts.roboto(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 15.0),
                                  if (double.tryParse(
                                              vihicalDriverDetailApiController
                                                  .vihicalDriverDetailModel!
                                                  .acceptedDDetail!
                                                  .tipPrice
                                                  .toString()) !=
                                          null &&
                                      (double.tryParse(
                                                  vihicalDriverDetailApiController
                                                      .vihicalDriverDetailModel!
                                                      .acceptedDDetail!
                                                      .tipPrice
                                                      .toString()) ??
                                              0.0) >
                                          0.0)
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Tip',
                                          style: GoogleFonts.roboto(
                                              fontSize: 16.0,
                                              fontWeight: FontWeight.w400),
                                        ),
                                        Text(
                                          '₹${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.tipPrice.toString()}',
                                          style: GoogleFonts.roboto(
                                            fontSize: 15.0,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ],
                                    ),
                                  if (double.tryParse(
                                              vihicalDriverDetailApiController
                                                  .vihicalDriverDetailModel!
                                                  .acceptedDDetail!
                                                  .tipPrice
                                                  .toString()) !=
                                          null &&
                                      (double.tryParse(
                                                  vihicalDriverDetailApiController
                                                      .vihicalDriverDetailModel!
                                                      .acceptedDDetail!
                                                      .tipPrice
                                                      .toString()) ??
                                              0.0) >
                                          0.0)
                                    SizedBox(
                                      height: 8,
                                    ),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Price',
                                        style: GoogleFonts.roboto(
                                            fontSize: 16.0,
                                            fontWeight: FontWeight.w400),
                                      ),
                                      Text(
                                        '₹${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.price.toString()}',
                                        style: GoogleFonts.roboto(
                                          fontSize: 15.0,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(
                                    height: 8,
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Total',
                                        style: GoogleFonts.roboto(
                                            fontSize: 16.0,
                                            fontWeight: FontWeight.w400),
                                      ),
                                      Text(
                                        '₹${(price + tipPrice).toStringAsFixed(2)}',
                                        style: GoogleFonts.roboto(
                                          fontSize: 15.0,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(
                                      height: 10.0), // Spacing below price
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Image.asset(
                                            'assets/images/cash_hand.png',
                                            height: 24,
                                            width: 24,
                                            fit: BoxFit.cover,
                                          ),
                                          const SizedBox(width: 8.0),
                                          Text(
                                            parcel_paymentname,
                                            style: GoogleFonts.roboto(
                                              fontSize: 16.sp,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Container(
                                        decoration: BoxDecoration(
                                            color: theamcolor.withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(8.0),
                                            border:
                                                Border.all(color: theamcolor)),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 10),
                                        child: GestureDetector(
                                          onTap: () async {
                                            final result =
                                                await showModalBottomSheet(
                                              // isDismissible: false,
                                              shape:
                                                  const RoundedRectangleBorder(
                                                borderRadius: BorderRadius.only(
                                                    topLeft:
                                                        Radius.circular(15),
                                                    topRight:
                                                        Radius.circular(15)),
                                              ),
                                              context: context,
                                              builder: (BuildContext context) {
                                                return StatefulBuilder(builder:
                                                    (context, setState) {
                                                  if (payment == 0) {
                                                    final cash =
                                                        paymentGetApiController
                                                            .paymentgetwayapi!
                                                            .paymentList!
                                                            .firstWhere((item) =>
                                                                item.name!
                                                                    .toLowerCase() ==
                                                                "cash");
                                                    payment = cash.id!;
                                                    parcel_paymentname =
                                                        cash.name!;
                                                  }

                                                  return ClipRRect(
                                                    borderRadius:
                                                        const BorderRadius.only(
                                                            topLeft:
                                                                Radius.circular(
                                                                    15),
                                                            topRight:
                                                                Radius.circular(
                                                                    15)),
                                                    child: Scaffold(
                                                      backgroundColor:
                                                          notifier.background,
                                                      floatingActionButtonLocation:
                                                          FloatingActionButtonLocation
                                                              .centerDocked,
                                                      floatingActionButton:
                                                          Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .only(
                                                                bottom: 10,
                                                                left: 10,
                                                                right: 10),
                                                        child: CommonButton(
                                                            containcolore:
                                                                theamcolor,
                                                            onPressed1:
                                                                () async {
                                                              bool success = await paymentGetApiController.updatePaymentApi(
                                                                  context:
                                                                      context,
                                                                  uid:
                                                                      "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.cId}",
                                                                  requestId:
                                                                      "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.id}",
                                                                  paymentId: payment
                                                                      .toString());

                                                              if (success) {
                                                                Navigator.pop(
                                                                    context,
                                                                    parcel_paymentname);
                                                              }
                                                            },
                                                            txt1: "CONTINUE".tr,
                                                            context: context),
                                                      ),
                                                      body: Container(
                                                        // height: 450,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: notifier
                                                              .containercolore,
                                                          borderRadius:
                                                              BorderRadius.only(
                                                                  topLeft: Radius
                                                                      .circular(
                                                                          15),
                                                                  topRight: Radius
                                                                      .circular(
                                                                          15)),
                                                        ),
                                                        child: Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .only(
                                                                  left: 10,
                                                                  right: 10,
                                                                  bottom: 50),
                                                          child: Column(
                                                            mainAxisAlignment:
                                                                MainAxisAlignment
                                                                    .start,
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .center,
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: <Widget>[
                                                              const SizedBox(
                                                                height: 13,
                                                              ),
                                                              Text(
                                                                  'Select your Payment'
                                                                      .tr,
                                                                  style: GoogleFonts.roboto(
                                                                      fontSize:
                                                                          18,
                                                                      color: notifier
                                                                          .textColor)),
                                                              const SizedBox(
                                                                height: 10,
                                                              ),
                                                              walleteamount == 0
                                                                  ? const SizedBox()
                                                                  : Row(
                                                                      children: [
                                                                        SvgPicture
                                                                            .asset(
                                                                          "assets/svgpicture/wallet.svg",
                                                                          height:
                                                                              30,
                                                                          color:
                                                                              theamcolor,
                                                                        ),
                                                                        const SizedBox(
                                                                          width:
                                                                              10,
                                                                        ),
                                                                        Text(
                                                                          "My Wallet (₹$walleteamount)",
                                                                          style:
                                                                              GoogleFonts.roboto(color: notifier.textColor),
                                                                        ),
                                                                        const Spacer(),
                                                                        Transform
                                                                            .scale(
                                                                          scale:
                                                                              0.8,
                                                                          child:
                                                                              CupertinoSwitch(
                                                                            value:
                                                                                switchValue,
                                                                            activeColor:
                                                                                theamcolor,
                                                                            onChanged:
                                                                                (bool value) {
                                                                              setState(() {
                                                                                switchValue = value;
                                                                              });
                                                                            },
                                                                          ),
                                                                        )
                                                                      ],
                                                                    ),
                                                              const SizedBox(
                                                                height: 10,
                                                              ),
                                                              Expanded(
                                                                child: ListView
                                                                    .separated(
                                                                        separatorBuilder:
                                                                            (context,
                                                                                index) {
                                                                          return const SizedBox(
                                                                              width: 0);
                                                                        },
                                                                        shrinkWrap:
                                                                            true,
                                                                        scrollDirection:
                                                                            Axis
                                                                                .vertical,
                                                                        itemCount: paymentGetApiController
                                                                            .paymentgetwayapi!
                                                                            .paymentList!
                                                                            .length,
                                                                        itemBuilder:
                                                                            (BuildContext context,
                                                                                int index) {
                                                                          return InkWell(
                                                                            onTap:
                                                                                () {
                                                                              setState(() {
                                                                                // payment = index;
                                                                                payment = paymentGetApiController.paymentgetwayapi!.paymentList![index].id!;
                                                                                parcel_paymentname = paymentGetApiController.paymentgetwayapi!.paymentList![index].name!;

                                                                                // paymentmethodId = paymentGetApiController.paymentgetwayapi!.paymentdata[index].id;
                                                                              });
                                                                            },
                                                                            child: paymentGetApiController.paymentgetwayapi!.paymentList![index].status == "0"
                                                                                ? const SizedBox()
                                                                                : Container(
                                                                                    height: 90,
                                                                                    margin: const EdgeInsets.only(left: 10, right: 10, top: 6, bottom: 6),
                                                                                    padding: const EdgeInsets.all(5),
                                                                                    decoration: BoxDecoration(
                                                                                      // color: Colors.yellowAccent,
                                                                                      // border: Border.all(color: payment == paymentGetApiController.paymentgetwayapi!.paymentList![index].id! ? theamcolore : Colors.grey.withOpacity(0.4)),
                                                                                      borderRadius: BorderRadius.circular(15),
                                                                                    ),
                                                                                    child: Center(
                                                                                      child: ListTile(
                                                                                        leading: Transform.translate(
                                                                                          offset: const Offset(-5, 0),
                                                                                          child: Container(
                                                                                            height: 60,
                                                                                            width: 60,
                                                                                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.grey.withOpacity(0.4)), image: DecorationImage(image: NetworkImage(Config.fullImageUrl(paymentGetApiController.paymentgetwayapi!.paymentList![index].image)))),
                                                                                          ),
                                                                                        ),
                                                                                        title: Padding(
                                                                                          padding: const EdgeInsets.only(bottom: 4),
                                                                                          child: Text(
                                                                                            paymentGetApiController.paymentgetwayapi!.paymentList![index].name.toString(),
                                                                                            style: GoogleFonts.roboto(fontSize: 16, color: notifier.textColor),
                                                                                            maxLines: 2,
                                                                                          ),
                                                                                        ),
                                                                                        subtitle: Padding(
                                                                                          padding: const EdgeInsets.only(bottom: 4),
                                                                                          child: Text(
                                                                                            paymentGetApiController.paymentgetwayapi!.paymentList![index].subTitle.toString(),
                                                                                            style: GoogleFonts.roboto(fontSize: 12, color: notifier.textColor),
                                                                                            maxLines: 2,
                                                                                          ),
                                                                                        ),
                                                                                        trailing: Transform.scale(
                                                                                          scale: 1.4,
                                                                                          child: Radio(
                                                                                            value: payment == paymentGetApiController.paymentgetwayapi!.paymentList![index].id! ? true : false,
                                                                                            fillColor: MaterialStatePropertyAll(theamcolor),
                                                                                            groupValue: true,
                                                                                            onChanged: (value) {
                                                                                              print(value);
                                                                                              setState(() {
                                                                                                payment = paymentGetApiController.paymentgetwayapi!.paymentList![index].id!;
                                                                                                parcel_paymentname = paymentGetApiController.paymentgetwayapi!.paymentList![index].name!;

                                                                                                selectedOption = value.toString();
                                                                                                selectBoring = paymentGetApiController.paymentgetwayapi!.paymentList![index].image.toString();
                                                                                              });
                                                                                            },
                                                                                          ),
                                                                                        ),
                                                                                      ),
                                                                                    ),
                                                                                  ),
                                                                          );
                                                                        }),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                });
                                              },
                                            );
                                            if (result != null) {
                                              setState(() {
                                                parcel_paymentname = result;
                                              });
                                            }
                                          },
                                          child: Text(
                                            'Change mode',
                                            style: GoogleFonts.roboto(
                                              fontSize: 14.sp,
                                              fontWeight: FontWeight.bold,
                                              color: theamcolor,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            SizedBox(
                              height: 16,
                            ),
                            statusridestart == "5"
                                ? const SizedBox()
                                : CommonOutLineButton(
                                    bordercolore: theamcolor,
                                    clore: theamcolor,
                                    onPressed1: () {
                                      // Get.back();
                                      Get.bottomSheet(StatefulBuilder(
                                        builder: (context, setState) {
                                          return Stack(
                                            clipBehavior: Clip.none,
                                            children: [
                                              Container(
                                                height: 500,
                                                width: Get.width,
                                                decoration: BoxDecoration(
                                                  color:
                                                      notifier.containercolore,
                                                  borderRadius:
                                                      BorderRadius.only(
                                                          topLeft:
                                                              Radius.circular(
                                                                  15),
                                                          topRight:
                                                              Radius.circular(
                                                                  15)),
                                                ),
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          left: 15, right: 15),
                                                  child: Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.start,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      const SizedBox(
                                                        height: 20,
                                                      ),
                                                      Text(
                                                        "Why do you want to cancel?",
                                                        style:
                                                            GoogleFonts.roboto(
                                                                color: notifier
                                                                    .textColor,
                                                                fontSize: 20,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold),
                                                      ),
                                                      const SizedBox(
                                                        height: 10,
                                                      ),
                                                      Text(
                                                        "Please provide the reason for cancellation",
                                                        style:
                                                            GoogleFonts.roboto(
                                                                color: notifier
                                                                    .textColor),
                                                      ),
                                                      const SizedBox(
                                                        height: 20,
                                                      ),
                                                      Expanded(
                                                        child: cancelRasonRequestApiController.cancelReasonModel ==
                                                                    null ||
                                                                cancelRasonRequestApiController
                                                                        .cancelReasonModel!
                                                                        .rideCancelList ==
                                                                    null
                                                            ? Center(
                                                                child:
                                                                    CircularProgressIndicator(color: theamcolor), // or empty state widget
                                                              )
                                                            : ListView
                                                                .separated(
                                                                    // physics: const NeverScrollableScrollPhysics(),
                                                                    separatorBuilder:
                                                                        (context,
                                                                            index) {
                                                                      return const SizedBox(
                                                                        width:
                                                                            0,
                                                                      );
                                                                    },
                                                                    shrinkWrap:
                                                                        true,
                                                                    scrollDirection:
                                                                        Axis
                                                                            .vertical,
                                                                    itemCount: cancelRasonRequestApiController
                                                                        .cancelReasonModel!
                                                                        .rideCancelList!
                                                                        .length,
                                                                    itemBuilder:
                                                                        (BuildContext
                                                                                context,
                                                                            int index) {
                                                                      return Padding(
                                                                        padding: const EdgeInsets
                                                                            .only(
                                                                            left:
                                                                                10,
                                                                            right:
                                                                                10),
                                                                        child:
                                                                            Column(
                                                                          children: [
                                                                            InkWell(
                                                                              onTap: () {
                                                                                setState(() {
                                                                                  cancel_id = cancelRasonRequestApiController.cancelReasonModel!.rideCancelList![index].id.toString();
                                                                                  // Get.back();

                                                                                  // Get.bottomSheet(StatefulBuilder(
                                                                                  //   builder: (context, setState) {
                                                                                  //     return Stack(
                                                                                  //       clipBehavior: Clip.none,
                                                                                  //       children: [
                                                                                  //         Container(
                                                                                  //           height: 500,
                                                                                  //           width: Get.width,
                                                                                  //           decoration: BoxDecoration(
                                                                                  //             color: notifier.containercolore,
                                                                                  //             borderRadius: BorderRadius.only(topLeft: Radius.circular(15), topRight: Radius.circular(15)),
                                                                                  //           ),
                                                                                  //           child: Padding(
                                                                                  //             padding: const EdgeInsets.only(left: 15, right: 15),
                                                                                  //             child: Column(
                                                                                  //               mainAxisAlignment: MainAxisAlignment.start,
                                                                                  //               crossAxisAlignment: CrossAxisAlignment.start,
                                                                                  //               children: [
                                                                                  //                 const SizedBox(
                                                                                  //                   height: 10,
                                                                                  //                 ),
                                                                                  //                 Center(
                                                                                  //                   child: Container(
                                                                                  //                     height: 5,
                                                                                  //                     width: 50,
                                                                                  //                     decoration: BoxDecoration(
                                                                                  //                       color: Colors.grey.withOpacity(0.4),
                                                                                  //                       borderRadius: BorderRadius.circular(10),
                                                                                  //                     ),
                                                                                  //                   ),
                                                                                  //                 ),
                                                                                  //                 // SizedBox(height: 20,),
                                                                                  //                 // const Image(image: AssetImage("assets/rapido.png")),
                                                                                  //                 lottie.Lottie.asset("assets/lottie/canceljson.json"),
                                                                                  //                 Text(
                                                                                  //                   "Are you sure you want to cancel this ride?",
                                                                                  //                   style: GoogleFonts.roboto(color: notifier.textColor, fontSize: 22),
                                                                                  //                   maxLines: 2,
                                                                                  //                 ),
                                                                                  //                 const SizedBox(
                                                                                  //                   height: 20,
                                                                                  //                 ),
                                                                                  //                 Text(
                                                                                  //                   "We have found captains near you, please wait for a while, your ride should be confirmed any minutes.",
                                                                                  //                   style: GoogleFonts.roboto(color: notifier.textColor, fontSize: 16),
                                                                                  //                   maxLines: 2,
                                                                                  //                 ),
                                                                                  //                 const Spacer(),
                                                                                  //                 CommonOutLineButton(clore: theamcolore, bordercolore: theamcolore, onPressed1: () {}, context: context, txt1: "Keep searching"),
                                                                                  //                 const SizedBox(
                                                                                  //                   height: 5,
                                                                                  //                 ),
                                                                                  //                 CommonButton(
                                                                                  //                     containcolore: theamcolore,
                                                                                  //                     onPressed1: () {
                                                                                  //                       vihicalCancelRideApiController.vihicalcancelapi(uid: useridgloable.toString(), lat: lathomecurrent.toString(), lon: longhomecurrent.toString(), cancel_id: cancel_id.toString(), request_id: request_id.toString()).then(
                                                                                  //                         (value) {
                                                                                  //                           socket.emit('Vehicle_Ride_Cancel', {
                                                                                  //                             'uid': "$useridgloable",
                                                                                  //                             'driverid': value["driverid"],
                                                                                  //                           });
                                                                                  //                           Get.close(2);
                                                                                  //                           // Get.offAll(MapScreen());
                                                                                  //                           // Get.to(PickupDropPoint(pagestate: false,bidding: homeApiController.homeapimodel!.categoryList![select1].bidding.toString(),));
                                                                                  //                           // Get.to(HomeScreen(latpic: latitudepick,longpic: longitudepick,latdrop: latitudedrop,longdrop: longitudedrop,destinationlat: destinationlat));
                                                                                  //                           // vihicaleridecancelemit();
                                                                                  //                         },
                                                                                  //                       );
                                                                                  //                     },
                                                                                  //                     context: context,
                                                                                  //                     txt1: "Cancel my ride"),
                                                                                  //                 const SizedBox(
                                                                                  //                   height: 5,
                                                                                  //                 ),
                                                                                  //               ],
                                                                                  //             ),
                                                                                  //           ),
                                                                                  //         ),
                                                                                  //         Positioned(
                                                                                  //           top: -50,
                                                                                  //           right: 5,
                                                                                  //           child: InkWell(
                                                                                  //             onTap: () {
                                                                                  //               Get.back();
                                                                                  //             },
                                                                                  //             child: Container(
                                                                                  //                 height: 40,
                                                                                  //                 width: 40,
                                                                                  //                 decoration: BoxDecoration(color: notifier.containercolore, shape: BoxShape.circle),
                                                                                  //                 child: Center(
                                                                                  //                     child: Image(
                                                                                  //                   image: AssetImage("assets/close.png"),
                                                                                  //                   height: 20,
                                                                                  //                   color: notifier.textColor,
                                                                                  //                 ))),
                                                                                  //           ),
                                                                                  //         )
                                                                                  //       ],
                                                                                  //     );
                                                                                  //   },
                                                                                  // ));
                                                                                });
                                                                              },
                                                                              child: ListTile(
                                                                                contentPadding: EdgeInsets.zero,
                                                                                // title: Text("Selected Wrong Pickup Location"),
                                                                                title: Text(
                                                                                  "${cancelRasonRequestApiController.cancelReasonModel!.rideCancelList![index].title}",
                                                                                  style: GoogleFonts.roboto(color: notifier.textColor),
                                                                                ),
                                                                                trailing: Radio<String>(
                                                                                  value: cancel_id,
                                                                                  groupValue: cancelRasonRequestApiController.cancelReasonModel!.rideCancelList![index].id.toString(),
                                                                                  fillColor: MaterialStatePropertyAll(theamcolor),
                                                                                  onChanged: (value) {
                                                                                    setState(() {
                                                                                      cancel_id = value!;
                                                                                    });
                                                                                  },
                                                                                ),
                                                                              ),
                                                                            ),
                                                                          ],
                                                                        ),
                                                                      );
                                                                    }),
                                                      ),
                                                      CommonButton(
                                                          containcolore:
                                                              theamcolor,
                                                          onPressed1: () {
                                                            vihicalCancelRideApiController
                                                                .vihicalcancelapi(
                                                                    uid: parcel_useridgloable
                                                                        .toString(),
                                                                    lat: lathomecurrent
                                                                        .toString(),
                                                                    lon: longhomecurrent
                                                                        .toString(),
                                                                    cancel_id:
                                                                        cancel_id
                                                                            .toString(),
                                                                    request_id:
                                                                        parcel_request_id
                                                                            .toString())
                                                                .then(
                                                              (value) {
                                                                socket.emit(
                                                                    'Vehicle_Ride_Cancel',
                                                                    {
                                                                      'uid':
                                                                          "$parcel_useridgloable",
                                                                      'driverid':
                                                                          value[
                                                                              "driverid"],
                                                                    });
                                                                // Explicitly tear down stale socket listeners
                                                                // so V_Driver_Location stops firing after cancel.
                                                                socket.off(
                                                                    'V_Driver_Location$parcel_useridgloable');
                                                                socket.off(
                                                                    'Vehicle_D_IAmHere');
                                                                socket.off(
                                                                    'Vehicle_Accept_Cancel${parcel_useridgloable}');
                                                                Get.close(2);
                                                                // Get.offAll(MapScreen());
                                                                // Get.to(PickupDropPoint(pagestate: false,bidding: homeApiController.homeapimodel!.categoryList![select1].bidding.toString(),));
                                                                // Get.to(HomeScreen(latpic: latitudepick,longpic: longitudepick,latdrop: latitudedrop,longdrop: longitudedrop,destinationlat: destinationlat));
                                                                // vihicaleridecancelemit();
                                                              },
                                                            );
                                                          },
                                                          context: context,
                                                          txt1: "Okay"),
                                                      SizedBox(
                                                        height: 16,
                                                      )
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              Positioned(
                                                top: -50,
                                                left: 5,
                                                child: InkWell(
                                                  onTap: () {
                                                    Get.back();
                                                  },
                                                  child: Container(
                                                      height: 40,
                                                      width: 40,
                                                      decoration: BoxDecoration(
                                                          color: notifier
                                                              .containercolore,
                                                          shape:
                                                              BoxShape.circle),
                                                      child: Center(
                                                          child: Image(
                                                        image: AssetImage(
                                                            "assets/arrow-left.png"),
                                                        height: 20,
                                                        color:
                                                            notifier.textColor,
                                                      ))),
                                                ),
                                              )
                                            ],
                                          );
                                        },
                                      ));
                                    },
                                    context: context,
                                    txt1: "Cancel Ride"),
                            const SizedBox(height: 16.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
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
          style: GoogleFonts.roboto(
            fontSize: 15.0,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.blue[700] : Colors.grey[700],
          ),
        ),
      ),
    );
  }
}

// driverdetailbottomsheet(){
// driverdetailbottomsheet(){
//   VihicalDriverDetailApiController vihicalDriverDetailApiController = Get.put(VihicalDriverDetailApiController());
//
//   return GetBuilder<VihicalDriverDetailApiController>(builder: (vihicalDriverDetailApiController) {
//     return Container(
//       height: 500,
//       decoration: const BoxDecoration(
//           color: Colors.red,
//           borderRadius: BorderRadius.only(topLeft: Radius.circular(15),topRight: Radius.circular(15))
//       ),
//     );
//   },);
//
// }

List prefrence = [];
List language = [];

driverdetailbottomsheet() {
  // VihicalDriverDetailApiController vihicalDriverDetailApiController = Get.put(VihicalDriverDetailApiController());
  DriverDetailApiController driverDetailApiController =
      Get.put(DriverDetailApiController());

  print("++++++:-------popopopopo+++++:---- ${parcel_driver_id.toString()}");

  driverDetailApiController
      .driverdetailApi(d_id: parcel_driver_id.toString())
      .then(
    (value) {
      prefrence = [];
      language = [];
      prefrence = driverDetailApiController
          .driverDetailApiModel!.dDetail!.prefrenceName
          .toString()
          .split(",");
      language = driverDetailApiController
          .driverDetailApiModel!.dDetail!.language
          .toString()
          .split(",");

      return Get.bottomSheet(
        isScrollControlled: true,
        StatefulBuilder(
          builder: (context, setState) {
            return GetBuilder<DriverDetailApiController>(
              builder: (driverDetailApiController) {
                return Container(
                  height: 600,
                  decoration: BoxDecoration(
                    color: notifier.containercolore,
                    borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(15),
                        topRight: Radius.circular(15)),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              height: 150,
                              width: Get.width,
                              decoration: BoxDecoration(
                                  // color: Colors.red,
                                  borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(15),
                                      topRight: Radius.circular(15)),
                                  image: DecorationImage(
                                      image: NetworkImage(
                                          Config.fullImageUrl(driverDetailApiController.driverDetailApiModel!.dDetail!.vehicleImage)),
                                      fit: BoxFit.cover)),
                            ),
                            Positioned(
                              left: 20,
                              bottom: -35,
                              child: Container(
                                height: 80,
                                width: 80,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    image: DecorationImage(
                                        image: NetworkImage(
                                            Config.fullImageUrl(driverDetailApiController.driverDetailApiModel!.dDetail!.profileImage)),
                                        fit: BoxFit.cover)),
                              ),
                            )
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 15, right: 15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              const SizedBox(
                                height: 50,
                              ),
                              Text(
                                "${driverDetailApiController.driverDetailApiModel!.dDetail!.firstName} ${driverDetailApiController.driverDetailApiModel!.dDetail!.lastName}",
                                style: GoogleFonts.roboto(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: notifier.textColor),
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Column(
                                    children: [
                                      Text(
                                        "Rating".tr,
                                        style: GoogleFonts.roboto(
                                            fontSize: 16,
                                            color: notifier.textColor),
                                      ),
                                      const SizedBox(
                                        height: 10,
                                      ),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.start,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Padding(
                                              padding:
                                                  const EdgeInsets.only(top: 1),
                                              child: Text(
                                                "${driverDetailApiController.driverDetailApiModel!.dDetail!.rating}",
                                                style: GoogleFonts.roboto(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.bold,
                                                    color: notifier.textColor),
                                              )),
                                          const SizedBox(
                                            width: 5,
                                          ),
                                          SvgPicture.asset(
                                            "assets/svgpicture/star-fill.svg",
                                            height: 20,
                                          ),
                                          // Icon(Icons.star,color: Colors.yellow,size: 20,)
                                        ],
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  Container(
                                    height: 60,
                                    width: 2,
                                    color: Colors.grey.withOpacity(0.4),
                                  ),
                                  const Spacer(),
                                  Column(
                                    children: [
                                      Text(
                                        "Trips".tr,
                                        style: GoogleFonts.roboto(
                                            fontSize: 16,
                                            color: notifier.textColor),
                                      ),
                                      const SizedBox(
                                        height: 10,
                                      ),
                                      Text(
                                        "${driverDetailApiController.driverDetailApiModel!.dDetail!.totCompleteOrder}",
                                        style: GoogleFonts.roboto(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: notifier.textColor),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  Container(
                                    height: 60,
                                    width: 2,
                                    color: Colors.grey.withOpacity(0.4),
                                  ),
                                  const Spacer(),
                                  Column(
                                    children: [
                                      Text(
                                        "Joined".tr,
                                        style: GoogleFonts.roboto(
                                            fontSize: 16,
                                            color: notifier.textColor),
                                      ),
                                      const SizedBox(
                                        height: 10,
                                      ),
                                      Text(
                                        "${driverDetailApiController.driverDetailApiModel!.dDetail!.joinDate.toString().split(" ").first}",
                                        style: GoogleFonts.roboto(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: notifier.textColor),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Text(
                                "Language".tr,
                                style: GoogleFonts.roboto(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: notifier.textColor),
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Wrap(
                                // spacing: 13,
                                runSpacing: 13,
                                // alignment: WrapAlignment.start,
                                // clipBehavior: Clip.none,
                                // crossAxisAlignment: WrapCrossAlignment.start,
                                // runAlignment: WrapAlignment.start,
                                spacing: 10,
                                // runSpacing: 5,
                                alignment: WrapAlignment.start,
                                clipBehavior: Clip.none,
                                crossAxisAlignment: WrapCrossAlignment.start,
                                runAlignment: WrapAlignment.start,
                                children: [
                                  for (int a = 0; a < language.length; a++)
                                    Builder(builder: (context) {
                                      return Container(
                                        height: 40,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 15, vertical: 8),
                                        // width: 100,
                                        // width: 50,
                                        // width: 10,
                                        decoration: BoxDecoration(
                                            border:
                                                Border.all(color: Colors.grey),
                                            borderRadius:
                                                BorderRadius.circular(25)),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              "${language[a]}",
                                              style: GoogleFonts.roboto(
                                                  color: notifier.textColor),
                                            ),
                                          ],
                                        ),
                                      );
                                    })
                                ],
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Text(
                                "Preference".tr,
                                style: GoogleFonts.roboto(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: notifier.textColor),
                              ),
                              const SizedBox(
                                height: 20,
                              ),
                              Wrap(
                                // spacing: 13,
                                runSpacing: 13,
                                // alignment: WrapAlignment.start,
                                // clipBehavior: Clip.none,
                                // crossAxisAlignment: WrapCrossAlignment.start,
                                // runAlignment: WrapAlignment.start,
                                spacing: 10,
                                // runSpacing: 5,
                                alignment: WrapAlignment.start,
                                clipBehavior: Clip.none,
                                crossAxisAlignment: WrapCrossAlignment.start,
                                runAlignment: WrapAlignment.start,
                                children: [
                                  for (int a = 0; a < prefrence.length; a++)
                                    Builder(builder: (context) {
                                      return Container(
                                        height: 40,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 15, vertical: 4),
                                        // width: 100,
                                        // width: 50,
                                        // width: 10,
                                        decoration: BoxDecoration(
                                            border:
                                                Border.all(color: Colors.grey),
                                            borderRadius:
                                                BorderRadius.circular(25)),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              "${prefrence[a]}",
                                              style: GoogleFonts.roboto(
                                                  color: notifier.textColor),
                                            ),
                                          ],
                                        ),
                                      );
                                    })
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
    },
  );
}
