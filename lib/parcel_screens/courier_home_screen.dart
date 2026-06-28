// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';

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
import 'package:poolpal/api_code/calculate_api_controller.dart';
import 'package:poolpal/api_code/vihical_calculate_api_controller.dart';
import 'package:poolpal/api_code_goods/get_receiver_controller.dart';
import 'package:poolpal/api_code_goods/modual_calculate_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_add_vehical_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_calculate_api_controller.dart';
import 'package:poolpal/api_model/payment_api_model.dart';
import 'package:poolpal/app_screen/counter_bottom_sheet.dart';
import 'package:poolpal/app_screen/map_screen.dart';
import 'package:poolpal/app_screen/my_ride_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/common_parcel_flow_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';
import 'package:poolpal/common_code/tip_controller.dart';
import 'package:poolpal/parcel_screens/add_receiver_details.dart';
import 'package:poolpal/parcel_screens/parcel_home_screen.dart';
import 'dart:ui' as ui;
import '../api_code/add_vehical_api_controller.dart';
import '../api_code/cancel_rason_request_api_controller.dart';
import '../api_code/coupon_payment_api_contoller.dart';
import '../api_code/home_wallet_api_controller.dart';
import '../api_code/vihical_driver_detail_api_controller.dart';
import '../common_code/colore_screen.dart';
import '../common_code/config.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:http/http.dart' as http;

class CourierHomeScreen extends StatefulWidget {
  final double latpic;
  final double longpic;
  final double latdrop;
  final double longdrop;
  final List<PointLatLng> destinationlat;
  final String couponId;
  final String payment;
  final List<int>? driverId;

  const CourierHomeScreen(
      {super.key,
      required this.latpic,
      required this.longpic,
      required this.latdrop,
      required this.longdrop,
      required this.destinationlat,
      required this.couponId,
      required this.payment,
      this.driverId});

  @override
  State<CourierHomeScreen> createState() => _CourierHomeScreenState();
}

class _CourierHomeScreenState extends State<CourierHomeScreen> {
  List<PointLatLng> _dropOffPoints = [];

  // Socate Code

  var decodeUid;
  // late IO.Socket socket;
  var currencyy;
  socketConnect() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    preferences.getString("currenci");
    if (uid == null) return;
    decodeUid = jsonDecode(uid);
    currencyy = "₹";

    parcel_useridgloable = decodeUid['id'];
    print("**** parcel home screen*****:--- ($parcel_useridgloable)");
    print("*********:--- ($currencyy)");

    setState(() {});

    socket.connect();

    _connectSocket();
  }

  @override
  void dispose() {
    // Remove only listeners this screen registered.
    // Do NOT call socket.dispose() — socket is a global owned by MapScreen.
    socket.off('connect');
    socket.off('disconnect');
    socket.off('connect_error');
    super.dispose();
  }

  _connectSocket() async {
    setState(() {
      // parcelMidseconde = modual_calculateController.modualCalculateApiModel!.caldriver![0].id!;
    });

    // Clear stacked listeners before re-adding
    socket.off('connect');
    socket.off('disconnect');
    socket.off('connect_error');
    socket.onConnect((data) =>
        print('[socket] Connection established Connected home screen'));
    socket.onConnectError(
        (data) => print('[socket] Connect Error home screen: $data'));
    socket.onDisconnect(
        (data) => print('[socket] Socket.IO server disconnected home screen'));

    print("*********midsecounde*********:--  ($parcelMidseconde)");
    print("*********midsecounde*********:--  ($parcelPrice)");
    parcelCalculateApiController
        .vihicalcalculateApi(
            uid: parcel_useridgloable.toString(),
            // mid: "11",
            mid: "$parcelMidseconde",
            weight: weight,
            pickup_lat_lon: "$latitudepick,$longitudepick",
            drop_lat_lon: "$latitudedrop,$longitudedrop",
            drop_lat_lon_list: onlypass)
        .then(
      (value) {
        print("-----------------:--- $value");
        // print("-----------------:--- ${parcelCalculateApiController.parcelCalculateModel!.caldriver!.length}");
        for (int i = 0;
            i <
                parcelCalculateApiController
                    .parcelCalculateModel!.calDriver!.length;
            i++) {
          vihicallocationsbiddingoff.add(LatLng(
              double.parse(parcelCalculateApiController
                  .parcelCalculateModel!.calDriver![i].latitude!),
              double.parse(parcelCalculateApiController
                  .parcelCalculateModel!.calDriver![i].longitude!)));
          _iconPathsbiddingoff.add(Config.fullImageUrl(
              parcelCalculateApiController
                  .parcelCalculateModel!.calDriver![i].image));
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
      parcelCalculateApiController
          .vihicalcalculateApi(
              uid: parcel_useridgloable.toString(),
              // mid: "11",
              mid: "$parcelMidseconde",
              weight: weight,
              pickup_lat_lon: "$latitudepick,$longitudepick",
              drop_lat_lon: "$latitudedrop,$longitudedrop",
              drop_lat_lon_list: onlypass)
          .then(
        (value) {
          for (int i = 0;
              i <
                  parcelCalculateApiController
                      .parcelCalculateModel!.calDriver!.length;
              i++) {
            vihicallocationsbiddingoff.add(LatLng(
                double.parse(parcelCalculateApiController
                    .parcelCalculateModel!.calDriver![i].latitude!),
                double.parse(parcelCalculateApiController
                    .parcelCalculateModel!.calDriver![i].longitude!)));
            _iconPathsbiddingoff.add(Config.fullImageUrl(
                parcelCalculateApiController
                    .parcelCalculateModel!.calDriver![i].image));
          }
          _addMarkers();
        },
      );
    });

    socket.on('accept_parcel_delivery$parcel_useridgloable',
        (acceptvehrequest) {
      socket.close();

      print("++++++ /acceptvehrequest/ ++++ :---  $acceptvehrequest");
      print("acceptvehrequest is of type: ${acceptvehrequest.runtimeType}");
      print("acceptvehrequest keys: ${acceptvehrequest.keys}");
      print("++++userid+++++: $parcel_useridgloable");
      print(
          "++++hjhhhhhhhhhhhhhhhhhh+++++: ${acceptvehrequest["request_id"].toString()}");
      print(
          "++++hjhhhhhhhhhhhhhhhhhh+++++: ${acceptvehrequest["uid"].toString()}");
      parcel_loadertimer = true;

      parcel_request_id = acceptvehrequest["request_id"].toString();
      parcel_driver_id = acceptvehrequest["uid"].toString();

      if (acceptvehrequest["c_id"]
          .toString()
          .contains(parcel_useridgloable.toString())) {
        print("condition done");
        driveridloader == false;
        print("condition done1");
        print("condition done0 ${context}");
        globalDriverAcceptClass.driverdetailfunction(
            context: context,
            lat: widget.latpic,
            long: widget.longpic,
            d_id: acceptvehrequest["uid"].toString(),
            request_id: addVihicalCalculateController
                .addParcelVehicalCalculateModel!.id
                .toString());
        // request_id: acceptvehrequest["request_id"].toString());
        print("condition done2");
      } else {
        print("condition not done");
      }
    });
  }

  socateempt() {
    socket.emit('parcel_delivery_request', {
      'requestid':
          addVihicalCalculateController.addParcelVehicalCalculateModel!.id,
      'driverid': parcelCalculateApiController.parcelCalculateModel!.driverId,
      'c_id': parcel_useridgloable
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

  GetReceiverController getReceiverController =
      Get.put(GetReceiverController());

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // getdata();
    parcelSelect = -1;
    parcelVehicalname = "";
    mapThemeStyle(context: context);

    // Fetch receiver data when this bottom sheet opens
    getReceiverController
        .getReceiverDetails(uid: parcel_useridgloable.toString())
        .then((value) {
      if (getReceiverController.previousReceiverModel != null) {
        final data = getReceiverController.previousReceiverModel!.data;

        // Pre-fill fields if data exists
        nameController.text = data?.receiverName ?? '';
        phoneController.text =
            data?.receiverPhone ?? ''; // or receiver_phone if added later
      }
    });

    setState(() {});
    // parcelMidseconde = modual_calculateController.modualCalculateApiModel!.caldriver![0].id!;

    socketConnect();

    // parcelMidseconde = modual_calculateController.modualCalculateApiModel!.caldriver![0].id!;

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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _zoomToFitAllMarkers();
      // _initializeMap();
    });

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
          parcel_paymentname =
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

  void _onMapCreated(GoogleMapController controller) async {
    mapController = controller;

    // Give map time to fully load
    await Future.delayed(const Duration(milliseconds: 300));

    _fitAllMarkersAndShiftUp();
  }

  Future<void> _fitAllMarkersAndShiftUp() async {
    // if (mapController == null) return;

    try {
      // Build all points
      List<LatLng> points = [
        LatLng(widget.latpic, widget.longpic),
        LatLng(widget.latdrop, widget.longdrop),
        ..._dropOffPoints.map((e) => LatLng(e.latitude, e.longitude)),
        ...vihicallocationsbiddingoff,
      ];

      if (points.isEmpty) return;

      // Compute bounds
      double minLat = points.first.latitude;
      double maxLat = points.first.latitude;
      double minLng = points.first.longitude;
      double maxLng = points.first.longitude;

      for (LatLng p in points) {
        minLat = min(minLat, p.latitude);
        maxLat = max(maxLat, p.latitude);
        minLng = min(minLng, p.longitude);
        maxLng = max(maxLng, p.longitude);
      }

      LatLngBounds bounds = LatLngBounds(
        southwest: LatLng(minLat, minLng),
        northeast: LatLng(maxLat, maxLng),
      );

      // First zoom to show everything
      await mapController.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 60), // 60px padding
      );

      await Future.delayed(const Duration(milliseconds: 300));

      // IMPORTANT: SHIFT MAP UP
      // Positive Y = shift up
      await mapController.animateCamera(
        CameraUpdate.scrollBy(0, 200), // Adjust between 160–260
      );
    } catch (e) {
      print("Map zoom error: $e");
      await _fallbackZoom();
    }
  }

  Future<void> _fallbackZoom() async {
    // if (mapController == null) return;

    double centerLat = (widget.latpic + widget.latdrop) / 2;
    double centerLng = (widget.longpic + widget.longdrop) / 2;

    await mapController!.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(centerLat, centerLng),
        13.5,
      ),
    );

    await Future.delayed(const Duration(milliseconds: 300));

    // Shift up so top-center works
    await mapController!.animateCamera(
      CameraUpdate.scrollBy(0, 200),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "${picktitle == "" ? "${pickupcontroller.text}" : picktitle}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            color: Colors.black,
                            fontSize: 16,
                          ),
                        ),
                        picksubtitle == ""
                            ? const SizedBox()
                            : Text(
                                picksubtitle,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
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

  Future<void> _zoomToFitAllMarkers() async {
    if (markers.isEmpty || mapController == null) return;

    LatLngBounds bounds = boundsFromMarkers(markers.values.toList());

    // Add padding for better visibility
    CameraUpdate cameraUpdate = CameraUpdate.newLatLngBounds(bounds, 100);

    // Check if bounds are valid (not zero)
    if (bounds.northeast.latitude != bounds.southwest.latitude ||
        bounds.northeast.longitude != bounds.southwest.longitude) {
      try {
        await mapController!.animateCamera(cameraUpdate);
      } catch (e) {
        // If bounds are too small or animation fails, zoom to a default level
        LatLng center = _calculateCenter(bounds);
        await mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(center, 15),
        );
      }
    }
  }

// Helper function to calculate bounds from markers
  LatLngBounds boundsFromMarkers(List<Marker> markers) {
    if (markers.isEmpty) {
      return LatLngBounds(
        southwest: const LatLng(0, 0),
        northeast: const LatLng(0, 0),
      );
    }

    double minLat = 90.0;
    double maxLat = -90.0;
    double minLng = 180.0;
    double maxLng = -180.0;

    for (Marker marker in markers) {
      final lat = marker.position.latitude;
      final lng = marker.position.longitude;

      minLat = minLat > lat ? lat : minLat;
      maxLat = maxLat < lat ? lat : maxLat;
      minLng = minLng > lng ? lng : minLng;
      maxLng = maxLng < lng ? lng : maxLng;
    }

    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

// Calculate center point of bounds
  LatLng _calculateCenter(LatLngBounds bounds) {
    return LatLng(
      (bounds.northeast.latitude + bounds.southwest.latitude) / 2,
      (bounds.northeast.longitude + bounds.southwest.longitude) / 2,
    );
  }

  Future _addMarker2(
      LatLng position, String id, BitmapDescriptor descriptor) async {
    final Uint8List markIcon = await getImages("assets/drop.png", 80);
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "${droptitle}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            color: Colors.black,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          dropsubtitle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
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

  _addMarker3(String id) async {
    for (int a = 0; a < _dropOffPoints.length; a++) {
      final Uint8List markIcon = await getImages("assets/drop.png", 80);
      MarkerId markerId = MarkerId(id[a]);

      // Assuming _dropOffPoints[a] is of type PointLatLng, convert it to LatLng
      LatLng position =
          LatLng(_dropOffPoints[a].latitude, _dropOffPoints[a].longitude);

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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${droptitlelist[a]["title"]}",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              color: Colors.black,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            "${droptitlelist[a]["subt"]}",
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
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
    setState(() {});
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

  ParcelModualCalculateController modual_calculateController = Get.find();
  ParcelCalculateApiController parcelCalculateApiController =
      Get.put(ParcelCalculateApiController());
  ParcelAddVehicalCalculateController addVihicalCalculateController =
      Get.put(ParcelAddVehicalCalculateController());

  VihicalDriverDetailApiController vihicalDriverDetailApiController =
      Get.put(VihicalDriverDetailApiController());
  PaymentGetApiController paymentGetApiController =
      Get.put(PaymentGetApiController());
  CancelRasonRequestApiController cancelRasonRequestApiController =
      Get.put(CancelRasonRequestApiController());
  GlobalParcelDriverAcceptClass globalDriverAcceptClass =
      Get.put(GlobalParcelDriverAcceptClass());
  HomeWalletApiController homeWalletApiController =
      Get.put(HomeWalletApiController());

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
        // return await Get.offAll(BottomNavBarScreen());
        return await Get.offAll(BottomNavBarScreen());
      },
      child: Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: true,
        backgroundColor: notifier.background,
        bottomNavigationBar: GetBuilder<ParcelModualCalculateController>(
            builder: (modual_calculateController) {
          return AnimatedPadding(
            duration: Duration(milliseconds: 200),
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: modual_calculateController.isLoading
                ? Center(child: CircularProgressIndicator(color: theamcolor))
                : SafeArea(
                    top: false,
                    left: false,
                    right: false,
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          // alignment: Alignment.bottomCenter,
                          padding: EdgeInsets.all(16),
                          // height: 440,
                          width: Get.width,
                          decoration: BoxDecoration(
                            color: notifier.containercolore,
                            borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(20),
                                topRight: Radius.circular(20)),
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Add Details',
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  'Receiver\'s Name',
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: nameController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter Receiver\'s Name',
                                    filled: true,
                                    fillColor: Colors.grey[200],
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Mobile number',
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  keyboardType: TextInputType.phone,
                                  controller: phoneController,
                                  inputFormatters: [
                                    LengthLimitingTextInputFormatter(10),
                                    FilteringTextInputFormatter.digitsOnly
                                  ],
                                  decoration: InputDecoration(
                                    hintText: 'Enter Mobile number',
                                    filled: true,
                                    fillColor: Colors.grey[200],
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const SizedBox(height: 24),
                                SizedBox(
                                  width: double.infinity,
                                  child: GradientButton(
                                    onPressed: () {
                                      nameController.text.trim().isEmpty
                                          ? showToastForDuration(
                                              "Please enter receiver name", 1)
                                          : phoneController.text.trim().isEmpty
                                              ? showToastForDuration(
                                                  "Please enter mobile number",
                                                  1)
                                              : phoneController.text
                                                          .trim()
                                                          .length <
                                                      10
                                                  ? showToastForDuration(
                                                      "Please enter valid mobile number",
                                                      1)
                                                  : null;
                                      if (nameController.text.trim().isEmpty ||
                                          phoneController.text.trim().isEmpty) {
                                        return;
                                      }
                                      tipController.selectedTip.value = 0;
                                      parcelTipPrice = 0.0;

                                      homeWalletApiController
                                          .homwwalleteApi(
                                              uid: parcel_useridgloable
                                                  .toString(),
                                              context: context)
                                          .then(
                                        (value) {
                                          print(
                                              "{{{{{[wallete}}}}}]:-- ${value["wallet_amount"]}");
                                          walleteamount = double.parse(
                                              value["wallet_amount"]);
                                          print(
                                              "[[[[[[[[[[[[[walleteamount]]]]]]]]]]]]]:-- ($walleteamount)");
                                        },
                                      );

                                      print(
                                          "pickupadd title:- ${picktitle == "" ? addresspickup : picktitle}");
                                      print("pickupadd sub :- $picksubtitle");
                                      print("dropadd title :- $droptitle");
                                      print("dropadd sub :- $dropsubtitle");
                                      print("list sub :- $droptitlelist");
                                      print(
                                          "99999999999999999999999999 :- ${widget.driverId}");

                                      print("222222mroal22222222 :- $mroal");

                                      percentValue = List.generate(
                                          4, (_) => 0.0,
                                          growable: true);
                                      setState(() {
                                        currentStoryIndex = 0;
                                        parcel_loadertimer = false;
                                      });

                                      addVihicalCalculateController
                                          .addvihicalcalculateApi(
                                              bidd_auto_status: "false",
                                              pickupadd: {
                                                "title": picktitle.isNotEmpty
                                                    ? picktitle
                                                    : (addresspickup
                                                                ?.toString()
                                                                .isNotEmpty ==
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
                                              droplistadd: droptitlelist,
                                              context: context,
                                              uid: parcel_useridgloable
                                                  .toString(),
                                              // uid: "",
                                              tot_km: "$parcelTotalkm",
                                              vehicle_id: parcelVehicle_id,
                                              tot_minute: parcelTot_time,
                                              tot_hour: parcelTot_hour,
                                              m_role: mroal,
                                              coupon_id: widget.couponId,
                                              payment_id: widget.payment,
                                              driverid: widget.driverId!,
                                              price: "$parcelPrice",
                                              pickup:
                                                  "$latitudepick,$longitudepick",
                                              drop:
                                                  "$latitudedrop,$longitudedrop",
                                              droplist: onlypass,
                                              parcel_description: 'Parcel',
                                              receiver_name:
                                                  nameController.text,
                                              receiver_phone:
                                                  phoneController.text)
                                          .then(
                                        (value) {
                                          print("+++++${value["id"]}");
                                          setState(() {
                                            currentStoryIndex = 0;
                                            parcel_loadertimer = false;
                                          });

                                          parcel_request_id =
                                              value["id"].toString();
                                          socateempt();
                                        },
                                      );
                                      parcelcommonbottomsheetrequestsend(
                                          context: context,
                                          uid: parcel_useridgloable.toString());

                                      // Get.back();
                                    },
                                    text: 'Confirm',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          );
        }),
        body: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(
                  target: LatLng(widget.latpic, widget.longpic), zoom: 15),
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
                  // Get.back();
                  Get.offAll(BottomNavBarScreen());
                },
                child: Container(
                  height: 46,
                  width: 46,
                  decoration: BoxDecoration(
                    color: notifier.containercolore,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                      child: Image(
                    image: AssetImage("assets/arrow-left.png"),
                    height: 26,
                    color: notifier.textColor,
                  )),
                ),
              ),
            ),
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
    // bool isSelected = selectedPrice == price;
    Color backgroundColor =
        isDefault == true ? theamcolor : theamcolor.withOpacity(0.1);
    // Color textColor = isSelected ? Colors.black : Colors.black;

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
}
