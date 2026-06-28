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
import 'package:poolpal/api_code/vihical_calculate_api_controller.dart';
import 'package:poolpal/api_code_goods/modual_calculate_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_add_vehical_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_calculate_api_controller.dart';
import 'package:poolpal/api_model/payment_api_model.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/counter_bottom_sheet.dart';
import 'package:poolpal/app_screen/map_screen.dart';
import 'package:poolpal/app_screen/my_ride_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/common_parcel_flow_screen.dart';
import 'package:poolpal/common_code/tip_controller.dart';
import 'package:poolpal/parcel_screens/add_receiver_details.dart';
import 'package:poolpal/parcel_screens/courier_home_screen.dart';
import 'dart:ui' as ui;
import '../api_code/add_vehical_api_controller.dart';
import '../api_code/cancel_rason_request_api_controller.dart';
import '../api_code/coupon_payment_api_contoller.dart';
import '../api_code/home_wallet_api_controller.dart';
import '../api_code/vihical_driver_detail_api_controller.dart';
import '../common_code/colore_screen.dart';
import '../common_code/please_wait_widget.dart';
import '../common_code/config.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:http/http.dart' as http;

int parcelMidseconde = 0;
// int select = 0;
int parcelSelect = -1;
double parcelPrice = 0.00;
double parcelTipPrice = 0.00;
double parcelTotalkm = 0.00;
String weight = '10';

String parcelTot_time = "";
String parcelTot_hour = "";
String parcelTot_secound = "";
String parcelVehicalname = "";
String parcelVehicalimage = "";
String parcelVehicle_id = "";

String parcel_extratime = "";

String parcel_timeincressstatus = "";
String parcel_request_id = "";
String parcel_driver_id = "";
var parcel_useridgloable;
String parcel_paymentname = "";

bool parcel_loadertimer = false;

bool parcel_otpstatus = false;

class ParcelHomeScreen extends StatefulWidget {
  final double latpic;
  final double longpic;
  final double latdrop;
  final double longdrop;
  final List<PointLatLng> destinationlat;

  const ParcelHomeScreen(
      {super.key,
      required this.latpic,
      required this.longpic,
      required this.latdrop,
      required this.longdrop,
      required this.destinationlat});

  @override
  State<ParcelHomeScreen> createState() => _ParcelHomeScreenState();
}

class _ParcelHomeScreenState extends State<ParcelHomeScreen> {
  List<PointLatLng> _dropOffPoints = [];

  // Socate Code

  var decodeUid;
  // late IO.Socket socket;
  var currencyy;
  socketConnect() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");
    var currency = preferences.getString("currenci");
    if (uid == null) return;
    decodeUid = jsonDecode(uid);
    currencyy = currency != null ? jsonDecode(currency) : "₹";

    parcel_useridgloable = decodeUid['id'];
    print("**** parcel home screen*****:--- ($parcel_useridgloable)");
    print("*********:--- ($currencyy)");

    setState(() {});

    // socket = IO.io(Config.imageurl,<String,dynamic>{
    //   'autoConnect': false,
    //   'transports': ['websocket'],
    //
    // });

    socket.connect();

    // socket.onConnect((_) {
    //   print('Connected');
    //   socket.emit('message', 'Hello from Flutter');
    // });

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
    socket.onConnect(
        (data) => print('[socket] Connection established Connected home screen'));
    socket.onConnectError((data) => print('[socket] Connect Error home screen: $data'));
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
        // for (int i = 0;
        //     i <
        //         parcelCalculateApiController
        //             .parcelCalculateModel!.calDriver!.length;
        //     i++) {
        //   vihicallocationsbiddingoff.add(LatLng(
        //       double.parse(parcelCalculateApiController
        //           .parcelCalculateModel!.calDriver![i].latitude!),
        //       double.parse(parcelCalculateApiController
        //           .parcelCalculateModel!.calDriver![i].longitude!)));
        //   _iconPathsbiddingoff.add(
        //       Config.fullImageUrl(parcelCalculateApiController.parcelCalculateModel!.calDriver![i].image));
        // }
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
            _iconPathsbiddingoff.add(
                Config.fullImageUrl(parcelCalculateApiController.parcelCalculateModel!.calDriver![i].image));
          }
          _addMarkers();
        },
      );
    });

    // Replace your socket.on callback with this:

    socket.on('accept_parcel_delivery$parcel_useridgloable',
        (acceptvehrequest) async {
      // Always check if widget is still mounted before using context
      if (!mounted) {
        print("[socket] Widget is no longer mounted, skipping socket callback");
        socket.close();
        return;
      }

      print("++++++ /acceptvehrequest/ ++++ :---  $acceptvehrequest");
      print("acceptvehrequest is of type: ${acceptvehrequest.runtimeType}");
      print("acceptvehrequest keys: ${acceptvehrequest.keys}");
      print("++++userid+++++: $parcel_useridgloable");
      print(
          "++++request_id+++++: ${acceptvehrequest["request_id"].toString()}");
      print("++++uid+++++: ${acceptvehrequest["uid"].toString()}");

      parcel_loadertimer = true;
      parcel_request_id = acceptvehrequest["request_id"].toString();
      parcel_driver_id = acceptvehrequest["uid"].toString();

      // Use mounted check before any context operations
      if (!mounted) return;

      if (acceptvehrequest["c_id"]
          .toString()
          .contains(parcel_useridgloable.toString())) {
        print("condition done");
        driveridloader = false; // Changed from == to =
        print("condition done1");
        print("condition done0");

        // Check mounted again before calling function with context
        if (mounted) {
          globalDriverAcceptClass.driverdetailfunction(
            context: context,
            lat: widget.latpic,
            long: widget.longpic,
            d_id: acceptvehrequest["uid"].toString(),
            request_id: addVihicalCalculateController
                .addParcelVehicalCalculateModel!.id
                .toString(),
          );
          print("condition done2");
        }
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

  @override
  void initState() {
    super.initState();
    // getdata();
    parcelSelect = -1;
    parcelVehicalname = "";
    mapThemeStyle(context: context);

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
    // _addMarker(LatLng(widget.latpic, widget.longpic), "origin",
    //     BitmapDescriptor.defaultMarker);

    // /// destination marker
    // _addMarker2(LatLng(widget.latdrop, widget.longdrop), "destination",
    //     BitmapDescriptor.defaultMarkerWithHue(90));

    // for (int a = 0; a < _dropOffPoints.length; a++) {
    //   _addMarker3("destination");
    // }

    /// origin marker
    _addMarker(LatLng(widget.latpic, widget.longpic), "origin",
        BitmapDescriptor.defaultMarker);

    /// Create markers for all destinations
    if (_dropOffPoints.length > 1) {
      for (int i = 0; i < _dropOffPoints.length; i++) {
        if (i == _dropOffPoints.length - 1) {
          // Last destination - show normal marker image
          _addLastDestinationMarker(
            LatLng(_dropOffPoints[i].latitude, _dropOffPoints[i].longitude),
            "last_destination",
            i,
          );
        } else {
          // First and middle destinations - show numbered markers
          _addNumberedMarker(
            LatLng(_dropOffPoints[i].latitude, _dropOffPoints[i].longitude),
            "destination_$i",
            "${i + 1}", // Number starting from 1
            i == 0 ? Colors.red : Colors.blue, // First is red, second is blue
          );
        }
      }
    } else {
      _addMarker2(LatLng(widget.latdrop, widget.longdrop), "destination",
          BitmapDescriptor.defaultMarkerWithHue(90));
    }

    getDirections(
        lat1: PointLatLng(widget.latpic, widget.longpic),
        lat2: PointLatLng(widget.latdrop, widget.longdrop),
        dropOffPoints: _dropOffPoints);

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
      await mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 60), // 60px padding
      );

      await Future.delayed(const Duration(milliseconds: 300));

      // IMPORTANT: SHIFT MAP UP
      // Positive Y = shift up
      await mapController!.animateCamera(
        CameraUpdate.scrollBy(0, 200), // Adjust between 160–260
      );
    } catch (e) {
      print("Map zoom error: $e");
      await _fallbackZoom();
    }
  }

  Future<void> _fallbackZoom() async {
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
    final Uint8List markIcon = await getImages("assets/drop.png", 80);
    MarkerId markerId = MarkerId(id);
    Marker marker = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(markIcon),
      position: position,
      consumeTapEvents: true,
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
                          style: GoogleFonts.roboto(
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
                                style: GoogleFonts.roboto(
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

  Future _addMarker2(
      LatLng position, String id, BitmapDescriptor descriptor) async {
    final Uint8List markIcon = await getImages("assets/pickup.png", 80);
    MarkerId markerId = MarkerId(id);
    Marker marker = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(markIcon),
      position: position,
      consumeTapEvents: true,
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
                          style: GoogleFonts.roboto(
                            color: Colors.black,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          dropsubtitle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.roboto(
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

  // For the last destination marker
  Future<void> _addLastDestinationMarker(
    LatLng position,
    String id,
    int index,
  ) async {
    Uint8List markIcon;

    // Check if we have a special "final destination" image
    try {
      markIcon = await getImages("assets/final_destination.png", 80);
    } catch (e) {
      // Fallback to regular drop image
      markIcon = await getImages("assets/drop.png", 80);
    }

    MarkerId markerId = MarkerId(id);
    Marker marker = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(markIcon),
      position: position,
      consumeTapEvents: true,
      onTap: () {
        _showFinalDestinationInfo(index);
      },
    );
    markers[markerId] = marker;
    setState(() {});
  }

// Special dialog for final destination
  void _showFinalDestinationInfo(int index) {
    showDialog(
      barrierColor: Colors.transparent,
      context: context,
      builder: (context) {
        return Dialog(
          alignment: Alignment(0, -0.25),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 8,
          child: Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Colors.white,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.green[50]!, Colors.white],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.green,
                      ),
                      child: Center(
                        child: Icon(
                          Icons.flag,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "Final Destination",
                        style: TextStyle(
                          color: Colors.green[800],
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Divider(color: Colors.green[100]),
                SizedBox(height: 8),
                if (droptitlelist.isNotEmpty && droptitlelist.length > index)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (droptitlelist[index]["title"] != null &&
                          droptitlelist[index]["title"].toString().isNotEmpty)
                        Text(
                          droptitlelist[index]["title"].toString(),
                          style: TextStyle(
                            color: Colors.grey[800],
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      if (droptitlelist[index]["subt"] != null &&
                          droptitlelist[index]["subt"].toString().isNotEmpty)
                        SizedBox(height: 4),
                      if (droptitlelist[index]["subt"] != null &&
                          droptitlelist[index]["subt"].toString().isNotEmpty)
                        Text(
                          droptitlelist[index]["subt"].toString(),
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                SizedBox(height: 8),
                Text(
                  "This is your final stop",
                  style: TextStyle(
                    color: Colors.green[600],
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getMarkerColor(int index) {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.pink,
      Colors.amber,
      Colors.indigo,
    ];

    // Cycle through colors if more destinations than colors
    return colors[index % colors.length];
  }

// Add numbered marker function
  Future<void> _addNumberedMarker(
    LatLng position,
    String id,
    String number,
    Color color,
  ) async {
    final Uint8List markIcon =
        await createDynamicNumberedMarker(number, color: color);

    MarkerId markerId = MarkerId(id);
    Marker marker = Marker(
      markerId: markerId,
      icon: BitmapDescriptor.fromBytes(markIcon),
      position: position,
      consumeTapEvents: true,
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
                          "Destination ${number}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.roboto(
                            color: Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          "${droptitlelist.isNotEmpty && droptitlelist.length > int.parse(number) - 1 ? droptitlelist[int.parse(number) - 1]["title"] ?? "" : ""}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.roboto(
                            color: Colors.black,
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

// Create numbered marker that adapts to different numbers (1, 2, 3, 4, etc.)
  Future<Uint8List> createDynamicNumberedMarker(String number,
      {Color color = Colors.red}) async {
    final pictureRecorder = ui.PictureRecorder();
    final canvas = ui.Canvas(pictureRecorder);
    final paint = ui.Paint();

    // Adjust size
    final isDoubleDigit = number.length > 1;
    final markerSize = isDoubleDigit ? 80.0 : 75.0;
    final fontSize = isDoubleDigit ? 28.0 : 32.0;

    // Draw diamond shape
    paint.color = color;
    final path = ui.Path()
      ..moveTo(markerSize / 2, 0) // Top point
      ..lineTo(markerSize, markerSize / 2) // Right point
      ..lineTo(markerSize / 2, markerSize) // Bottom point
      ..lineTo(0, markerSize / 2) // Left point
      ..close();

    canvas.drawPath(path, paint);

    // White border
    paint.color = Colors.white;
    paint.style = ui.PaintingStyle.stroke;
    paint.strokeWidth = 3;
    canvas.drawPath(path, paint);

    // Draw number
    final paragraphBuilder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        fontSize: fontSize,
        fontWeight: ui.FontWeight.bold,
        textAlign: ui.TextAlign.center,
      ),
    );

    paragraphBuilder.pushStyle(ui.TextStyle(
      color: Colors.white,
      fontSize: fontSize,
      fontWeight: ui.FontWeight.bold,
    ));

    paragraphBuilder.addText(number);

    final paragraph = paragraphBuilder.build();
    paragraph.layout(ui.ParagraphConstraints(width: markerSize));

    // Center the text
    final x = markerSize / 2 - paragraph.width / 2;
    final y = markerSize / 2 - paragraph.height / 2;

    canvas.drawParagraph(paragraph, ui.Offset(x, y));

    final picture = pictureRecorder.endRecording();
    final image = await picture.toImage(markerSize.toInt(), markerSize.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    return byteData!.buffer.asUint8List();
  }

// Alternative: Pin-shaped markers
  Future<Uint8List> createPinNumberedMarker(String number,
      {Color color = Colors.red}) async {
    final pictureRecorder = ui.PictureRecorder();
    final canvas = ui.Canvas(pictureRecorder);
    final paint = ui.Paint();

    // Dimensions
    const double width = 50.0;
    const double height = 70.0;
    const double circleRadius = 20.0;
    const double tailHeight = 15.0;

    // Draw main circle
    paint.color = color;
    canvas.drawCircle(
      ui.Offset(width / 2, width / 2),
      circleRadius,
      paint,
    );

    // Draw tail (triangle)
    final tailPath = ui.Path()
      ..moveTo(width / 2 - tailHeight / 2, width)
      ..lineTo(width / 2 + tailHeight / 2, width)
      ..lineTo(width / 2, width + tailHeight)
      ..close();
    canvas.drawPath(tailPath, paint);

    // Draw white border
    paint.color = Colors.white;
    paint.style = ui.PaintingStyle.stroke;
    paint.strokeWidth = 2;
    canvas.drawCircle(
      ui.Offset(width / 2, width / 2),
      circleRadius,
      paint,
    );

    // Draw number
    final paragraphBuilder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        fontSize: 20,
        fontWeight: ui.FontWeight.bold,
        textAlign: ui.TextAlign.center,
      ),
    );

    paragraphBuilder.pushStyle(ui.TextStyle(
      color: Colors.white,
      fontSize: 20,
      fontWeight: ui.FontWeight.bold,
    ));

    paragraphBuilder.addText(number);

    final paragraph = paragraphBuilder.build();
    paragraph.layout(ui.ParagraphConstraints(width: width));

    // Center the text in circle
    final x = width / 2 - paragraph.width / 2;
    final y = width / 2 - paragraph.height / 2;

    canvas.drawParagraph(paragraph, ui.Offset(x, y));

    final picture = pictureRecorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    return byteData!.buffer.asUint8List();
  }

  // Modified _addMarker3 for normal markers
  // Future _addMarker3(LatLng position, String id, String number,
  //     BitmapDescriptor descriptor) async {
  //   final Uint8List markIcon;

  //   if (number.isNotEmpty) {
  //     // Create custom numbered marker
  //     markIcon = await createNumberedMarker(number);
  //   } else {
  //     // Use normal marker
  //     markIcon = await getImages("assets/drop.png", 80);
  //   }

  //   MarkerId markerId = MarkerId(id);
  //   Marker marker = Marker(
  //       markerId: markerId,
  //       icon: BitmapDescriptor.fromBytes(markIcon),
  //       position: position,
  //       onTap: () {
  //         // showDialog(
  //         //   barrierColor: Colors.transparent,
  //         //   context: context,
  //         //   builder: (context) {
  //         //     return StatefulBuilder(
  //         //       builder: (context, setState) {
  //         //         return Dialog(
  //         //           alignment: const Alignment(0, -0.25),
  //         //           shape: RoundedRectangleBorder(
  //         //             borderRadius: BorderRadius.circular(15),
  //         //           ),
  //         //           elevation: 0,
  //         //           child: Container(
  //         //             width: 50,
  //         //             padding: const EdgeInsets.all(10),
  //         //             decoration: BoxDecoration(
  //         //               borderRadius: BorderRadius.circular(15),
  //         //               color: Colors.white,
  //         //             ),
  //         //             child: Column(
  //         //               mainAxisSize: MainAxisSize.min,
  //         //               crossAxisAlignment: CrossAxisAlignment.start,
  //         //               children: [
  //         //                 Text(
  //         //                   "${droptitlelist[a]["title"]}",
  //         //                   maxLines: 1,
  //         //                   overflow: TextOverflow.ellipsis,
  //         //                   style: GoogleFonts.roboto(
  //         //                     color: Colors.black,
  //         //                     fontSize: 16,
  //         //                   ),
  //         //                 ),
  //         //                 Text(
  //         //                   "${droptitlelist[a]["subt"]}",
  //         //                   maxLines: 3,
  //         //                   overflow: TextOverflow.ellipsis,
  //         //                   style: GoogleFonts.roboto(
  //         //                     color: Colors.grey,
  //         //                     fontSize: 14,
  //         //                   ),
  //         //                 ),
  //         //               ],
  //         //             ),
  //         //           ),
  //         //         );
  //         //       },
  //         //     );
  //         //   },
  //         // );
  //       });
  //   markers[markerId] = marker;
  // }

  // _addMarker3(String id) async {
  //   for (int a = 0; a < _dropOffPoints.length; a++) {
  //     final Uint8List markIcon = await getImages("assets/drop.png", 80);
  //     MarkerId markerId = MarkerId(id[a]);

  //     // Assuming _dropOffPoints[a] is of type PointLatLng, convert it to LatLng
  //     LatLng position =
  //         LatLng(_dropOffPoints[a].latitude, _dropOffPoints[a].longitude);

  //     Marker marker = Marker(
  //       markerId: markerId,
  //       icon: BitmapDescriptor.fromBytes(markIcon),
  //       position: position,
  //       onTap: () {
  //         showDialog(
  //           barrierColor: Colors.transparent,
  //           context: context,
  //           builder: (context) {
  //             return StatefulBuilder(
  //               builder: (context, setState) {
  //                 return Dialog(
  //                   alignment: const Alignment(0, -0.25),
  //                   shape: RoundedRectangleBorder(
  //                     borderRadius: BorderRadius.circular(15),
  //                   ),
  //                   elevation: 0,
  //                   child: Container(
  //                     width: 50,
  //                     padding: const EdgeInsets.all(10),
  //                     decoration: BoxDecoration(
  //                       borderRadius: BorderRadius.circular(15),
  //                       color: Colors.white,
  //                     ),
  //                     child: Column(
  //                       mainAxisSize: MainAxisSize.min,
  //                       crossAxisAlignment: CrossAxisAlignment.start,
  //                       children: [
  //                         Text(
  //                           "${droptitlelist[a]["title"]}",
  //                           maxLines: 1,
  //                           overflow: TextOverflow.ellipsis,
  //                           style: GoogleFonts.roboto(
  //                             color: Colors.black,
  //                             fontSize: 16,
  //                           ),
  //                         ),
  //                         Text(
  //                           "${droptitlelist[a]["subt"]}",
  //                           maxLines: 3,
  //                           overflow: TextOverflow.ellipsis,
  //                           style: GoogleFonts.roboto(
  //                             color: Colors.grey,
  //                             fontSize: 14,
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),
  //                 );
  //               },
  //             );
  //           },
  //         );
  //       },
  //     );

  //     markers[markerId] = marker;
  //   }
  // }

  Future<Uint8List> createNumberedMarker(String number,
      {Color color = Colors.red}) async {
    final pictureRecorder = ui.PictureRecorder();
    final canvas = ui.Canvas(pictureRecorder);
    final paint = ui.Paint();
    final textPaint = ui.Paint();

    // Define marker dimensions
    const double width = 60.0;
    const double height = 80.0;
    const double borderRadius = 8.0;
    const double triangleHeight = 15.0;

    // Draw main body (rounded rectangle)
    paint.color = color;

    // Create a path for the marker shape (rounded rectangle with triangle at bottom)
    final path = ui.Path()
      ..moveTo(borderRadius, 0)
      ..lineTo(width - borderRadius, 0)
      ..arcToPoint(
        ui.Offset(width, borderRadius),
        radius: ui.Radius.circular(borderRadius),
      )
      ..lineTo(width, height - triangleHeight - borderRadius)
      ..arcToPoint(
        ui.Offset(width - borderRadius, height - triangleHeight),
        radius: ui.Radius.circular(borderRadius),
      )
      ..lineTo(width / 2 + triangleHeight / 2, height - triangleHeight)
      ..lineTo(width / 2, height)
      ..lineTo(width / 2 - triangleHeight / 2, height - triangleHeight)
      ..lineTo(borderRadius, height - triangleHeight)
      ..arcToPoint(
        ui.Offset(0, height - triangleHeight - borderRadius),
        radius: ui.Radius.circular(borderRadius),
      )
      ..lineTo(0, borderRadius)
      ..arcToPoint(
        ui.Offset(borderRadius, 0),
        radius: ui.Radius.circular(borderRadius),
      )
      ..close();

    canvas.drawPath(path, paint);

    // Draw white border
    paint.color = Colors.white;
    paint.style = ui.PaintingStyle.stroke;
    paint.strokeWidth = 2.0;
    canvas.drawPath(path, paint);

    // Draw number
    final paragraphBuilder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        fontSize: 24,
        fontWeight: ui.FontWeight.bold,
        textAlign: ui.TextAlign.center,
      ),
    );

    paragraphBuilder.pushStyle(ui.TextStyle(
      color: Colors.white,
      fontSize: 22,
      fontWeight: ui.FontWeight.bold,
      shadows: [
        ui.Shadow(
          color: Colors.black.withOpacity(0.3),
          offset: ui.Offset(1, 1),
          blurRadius: 2,
        ),
      ],
    ));

    paragraphBuilder.addText(number);

    final paragraph = paragraphBuilder.build();
    paragraph.layout(ui.ParagraphConstraints(width: width));

    // Center the text in the marker body (above the triangle)
    final x = width / 2 - paragraph.width / 2;
    final y = (height - triangleHeight) / 2 - paragraph.height / 2;

    canvas.drawParagraph(paragraph, ui.Offset(x, y));

    final picture = pictureRecorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    return byteData!.buffer.asUint8List();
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

  ParcelModualCalculateController modual_calculateController =
      Get.put(ParcelModualCalculateController());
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

      /// origin marker
      _addMarker(LatLng(widget.latpic, widget.longpic), "origin",
          BitmapDescriptor.defaultMarker);

      /// Create markers for all destinations
      if (_dropOffPoints.length > 1) {
        for (int i = 0; i < _dropOffPoints.length; i++) {
          if (i == _dropOffPoints.length - 1) {
            // Last destination - show normal marker image
            _addLastDestinationMarker(
              LatLng(_dropOffPoints[i].latitude, _dropOffPoints[i].longitude),
              "last_destination",
              i,
            );
          } else {
            // First and middle destinations - show numbered markers
            _addNumberedMarker(
              LatLng(_dropOffPoints[i].latitude, _dropOffPoints[i].longitude),
              "destination_$i",
              "${i + 1}", // Number starting from 1
              i == 0 ? Colors.red : Colors.blue, // First is red, second is blue
            );
          }
        }
      } else {
        _addMarker2(LatLng(widget.latdrop, widget.longdrop), "destination",
            BitmapDescriptor.defaultMarkerWithHue(90));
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
        bottomNavigationBar: GetBuilder<ParcelModualCalculateController>(
            builder: (modual_calculateController) {
          return modual_calculateController.isLoading
              ? const Center(child: PleaseWaitWidget(textColor: Colors.black87))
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
                        height: 440,
                        width: Get.width,
                      decoration: BoxDecoration(
                        color: notifier.containercolore,
                        borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(20),
                            topRight: Radius.circular(20)),
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            const SizedBox(
                              height: 10,
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: modual_calculateController
                                      .parcelModualCalculateApiModel!
                                      .calDriver!
                                      .isEmpty
                                  ? Center(
                                      child: Text(
                                      "No Vehicle Data found",
                                      style: GoogleFonts.roboto(
                                          color: notifier.textColor),
                                    ))
                                  : ListView.separated(
                                      separatorBuilder: (context, index) {
                                        return const SizedBox(height: 15);
                                      },
                                      shrinkWrap: true,
                                      scrollDirection: Axis.vertical,
                                      // physics: BouncingScrollPhysics(),
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      itemCount: modual_calculateController
                                          .parcelModualCalculateApiModel!
                                          .calDriver!
                                          .length,
                                      itemBuilder:
                                          (BuildContext context, int index) {
                                        return InkWell(
                                          onTap: () {
                                            setState(() {
                                              parcelSelect = index;
                                              // markers.clear();
                                              vihicallocationsbiddingoff
                                                  .clear();
                                              _iconPathsbiddingoff.clear();
                                              print(
                                                  "++++vihicallocationsbiddingoff+++++:-- $vihicallocationsbiddingoff");
                                              print(
                                                  "+++++_iconPathsbiddingoff++++++++++:-- $_iconPathsbiddingoff");
                                              setState(() {});

                                              parcelMidseconde =
                                                  modual_calculateController
                                                      .parcelModualCalculateApiModel!
                                                      .calDriver![index]
                                                      .id!;
                                              weight = modual_calculateController
                                                  .parcelModualCalculateApiModel!
                                                  .calDriver![index]
                                                  .maxWeightKg!
                                                  .toString();
                                              parcelPrice = double.parse(
                                                  modual_calculateController
                                                      .parcelModualCalculateApiModel!
                                                      .calDriver![index]
                                                      .dropPrice!
                                                      .toString());
                                              parcelTotalkm = double.parse(
                                                  modual_calculateController
                                                      .parcelModualCalculateApiModel!
                                                      .calDriver![index]
                                                      .dropKm!
                                                      .toString());
                                              parcelTot_time =
                                                  modual_calculateController
                                                      .parcelModualCalculateApiModel!
                                                      .calDriver![index]
                                                      .dropTime!
                                                      .toString();
                                              parcelTot_hour =
                                                  modual_calculateController
                                                      .parcelModualCalculateApiModel!
                                                      .calDriver![index]
                                                      .dropHour!
                                                      .toString();
                                              parcelTot_secound = "0";

                                              setState(() {
                                                parcelVehicalname =
                                                    modual_calculateController
                                                        .parcelModualCalculateApiModel!
                                                        .calDriver![index]
                                                        .name!
                                                        .toString();
                                                parcelVehicalimage =
                                                    modual_calculateController
                                                        .parcelModualCalculateApiModel!
                                                        .calDriver![index]
                                                        .image!
                                                        .toString();
                                                parcelVehicle_id =
                                                    modual_calculateController
                                                        .parcelModualCalculateApiModel!
                                                        .calDriver![index]
                                                        .id!
                                                        .toString();
                                              });
                                              print(
                                                  "+++++dropprice++++++++++:-- $parcelPrice");

                                              parcelCalculateApiController
                                                  .vihicalcalculateApi(
                                                      uid: parcel_useridgloable
                                                          .toString(),
                                                      mid: parcelMidseconde
                                                          .toString(),
                                                      weight: weight,
                                                      pickup_lat_lon:
                                                          "$latitudepick,$longitudepick",
                                                      drop_lat_lon:
                                                          "$latitudedrop,$longitudedrop",
                                                      drop_lat_lon_list:
                                                          onlypass)
                                                  .then(
                                                (value) {
                                                  setState(() {});

                                                  if (value["Result"] == true) {
                                                    for (int i = 0;
                                                        i <
                                                            parcelCalculateApiController
                                                                .parcelCalculateModel!
                                                                .calDriver!
                                                                .length;
                                                        i++) {
                                                      // print("+++parcelCalculateApiController.parcelCalculateModel!.caldriver!.length+++:-- ${parcelCalculateApiController.parcelCalculateModel!.caldriver!.length}");
                                                      vihicallocationsbiddingoff.add(LatLng(
                                                          double.parse(
                                                              parcelCalculateApiController
                                                                  .parcelCalculateModel!
                                                                  .calDriver![i]
                                                                  .latitude!),
                                                          double.parse(
                                                              parcelCalculateApiController
                                                                  .parcelCalculateModel!
                                                                  .calDriver![i]
                                                                  .longitude!)));
                                                      _iconPathsbiddingoff.add(
                                                          Config.fullImageUrl(parcelCalculateApiController.parcelCalculateModel!.calDriver![i].image));
                                                    }
                                                    _addMarkers();
                                                  } else {
                                                    markers.clear();

                                                    /// origin marker
                                                    _addMarker(
                                                        LatLng(widget.latpic,
                                                            widget.longpic),
                                                        "origin",
                                                        BitmapDescriptor
                                                            .defaultMarker);

                                                    /// Create markers for all destinations
                                                    if (_dropOffPoints.length >
                                                        1) {
                                                      for (int i = 0;
                                                          i <
                                                              _dropOffPoints
                                                                  .length;
                                                          i++) {
                                                        if (i ==
                                                            _dropOffPoints
                                                                    .length -
                                                                1) {
                                                          // Last destination - show normal marker image
                                                          _addLastDestinationMarker(
                                                            LatLng(
                                                                _dropOffPoints[
                                                                        i]
                                                                    .latitude,
                                                                _dropOffPoints[
                                                                        i]
                                                                    .longitude),
                                                            "last_destination",
                                                            i,
                                                          );
                                                        } else {
                                                          // First and middle destinations - show numbered markers
                                                          _addNumberedMarker(
                                                            LatLng(
                                                                _dropOffPoints[
                                                                        i]
                                                                    .latitude,
                                                                _dropOffPoints[
                                                                        i]
                                                                    .longitude),
                                                            "destination_$i",
                                                            "${i + 1}", // Number starting from 1
                                                            i == 0
                                                                ? Colors.red
                                                                : Colors
                                                                    .blue, // First is red, second is blue
                                                          );
                                                        }
                                                      }
                                                    } else {
                                                      _addMarker2(
                                                          LatLng(widget.latdrop,
                                                              widget.longdrop),
                                                          "destination",
                                                          BitmapDescriptor
                                                              .defaultMarkerWithHue(
                                                                  90));
                                                    }

                                                    getDirections(
                                                        lat1: PointLatLng(
                                                            widget.latpic,
                                                            widget.longpic),
                                                        lat2: PointLatLng(
                                                            widget.latdrop,
                                                            widget.longdrop),
                                                        dropOffPoints:
                                                            _dropOffPoints);
                                                  }
                                                },
                                              );
                                              // print("+++parcelMidseconde+++:-- ${parcelMidseconde}");
                                            });
                                          },
                                          child: Container(
                                            width: Get.width,
                                            margin: const EdgeInsets.only(
                                                bottom: 6),
                                            decoration: BoxDecoration(
                                              color: parcelSelect == index
                                                  ? theamcolor.withOpacity(0.06)
                                                  : notifier.containercolore,
                                              border: Border.all(
                                                  color: parcelSelect == index
                                                      ? theamcolor
                                                      : Colors.grey.shade200,
                                                  width: parcelSelect == index
                                                      ? 2
                                                      : 1),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              boxShadow: parcelSelect == index
                                                  ? [
                                                      BoxShadow(
                                                        color: theamcolor
                                                            .withOpacity(0.12),
                                                        spreadRadius: 0,
                                                        blurRadius: 10,
                                                        offset:
                                                            const Offset(0, 3),
                                                      ),
                                                    ]
                                                  : [
                                                      BoxShadow(
                                                        color: Colors.black
                                                            .withOpacity(0.03),
                                                        spreadRadius: 0,
                                                        blurRadius: 4,
                                                        offset:
                                                            const Offset(0, 1),
                                                      ),
                                                    ],
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.all(12.0),
                                              child: Row(
                                                children: [
                                                  // Vehicle image
                                                  Container(
                                                    height: 50,
                                                    width: 50,
                                                    decoration: BoxDecoration(
                                                      color: parcelSelect ==
                                                              index
                                                          ? Colors.white
                                                          : Colors.grey.shade50,
                                                      shape: BoxShape.circle,
                                                      border: Border.all(
                                                        color: parcelSelect ==
                                                                index
                                                            ? theamcolor
                                                                .withOpacity(
                                                                    0.3)
                                                            : Colors
                                                                .grey.shade200,
                                                        width: 2,
                                                      ),
                                                    ),
                                                    child: ClipOval(
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .all(6.0),
                                                        child: Image.network(
                                                          Config.fullImageUrl(modual_calculateController.parcelModualCalculateApiModel!.calDriver![index].image),
                                                          fit: BoxFit.contain,
                                                          errorBuilder:
                                                              (context, error,
                                                                  stackTrace) {
                                                            return Image.asset(
                                                              'assets/images/Motorcycle.png',
                                                              fit: BoxFit
                                                                  .contain,
                                                            );
                                                          },
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  // Vehicle details
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Row(
                                                          children: [
                                                            Expanded(
                                                              child: Text(
                                                                '${modual_calculateController.parcelModualCalculateApiModel!.calDriver![index].name}',
                                                                style:
                                                                    GoogleFonts
                                                                        .roboto(
                                                                  color: notifier
                                                                      .textColor,
                                                                  fontSize: 16,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  letterSpacing:
                                                                      -0.2,
                                                                ),
                                                                maxLines: 1,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                              ),
                                                            ),
                                                            // Arrival time
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      horizontal:
                                                                          6,
                                                                      vertical:
                                                                          3),
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: Colors
                                                                    .green
                                                                    .shade50,
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            12),
                                                              ),
                                                              child: Row(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .min,
                                                                children: [
                                                                  Icon(
                                                                    Icons
                                                                        .access_time_rounded,
                                                                    color: Colors
                                                                        .green
                                                                        .shade700,
                                                                    size: 11,
                                                                  ),
                                                                  const SizedBox(
                                                                      width: 3),
                                                                  Text(
                                                                    '${modual_calculateController.parcelModualCalculateApiModel!.calDriver![index].driverPickupTime}m',
                                                                    style: GoogleFonts
                                                                        .roboto(
                                                                      color: Colors
                                                                          .green
                                                                          .shade700,
                                                                      fontSize:
                                                                          10,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        const SizedBox(
                                                            height: 4),
                                                        Row(
                                                          children: [
                                                            if (parcelSelect ==
                                                                index)
                                                              Container(
                                                                margin:
                                                                    const EdgeInsets
                                                                        .only(
                                                                        right:
                                                                            6),
                                                                padding: const EdgeInsets
                                                                    .symmetric(
                                                                    horizontal:
                                                                        6,
                                                                    vertical:
                                                                        2),
                                                                decoration:
                                                                    BoxDecoration(
                                                                  color: theamcolor
                                                                      .withOpacity(
                                                                          0.1),
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              6),
                                                                ),
                                                                child: Row(
                                                                  mainAxisSize:
                                                                      MainAxisSize
                                                                          .min,
                                                                  children: [
                                                                    Icon(
                                                                      Icons
                                                                          .person_outline_rounded,
                                                                      size: 11,
                                                                      color:
                                                                          theamcolor,
                                                                    ),
                                                                    const SizedBox(
                                                                        width:
                                                                            3),
                                                                    Text(
                                                                      "${modual_calculateController.parcelModualCalculateApiModel!.calDriver![index].passengerCapacity ?? 0}",
                                                                      style: GoogleFonts
                                                                          .roboto(
                                                                        color:
                                                                            theamcolor,
                                                                        fontSize:
                                                                            10,
                                                                        fontWeight:
                                                                            FontWeight.w600,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            Expanded(
                                                              child: Text(
                                                                'Drop ${modual_calculateController.parcelModualCalculateApiModel!.calDriver![index].driverPickupDrop}',
                                                                style:
                                                                    GoogleFonts
                                                                        .roboto(
                                                                  color: Colors
                                                                      .grey
                                                                      .shade600,
                                                                  fontSize: 11,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w400,
                                                                ),
                                                                maxLines: 1,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  // Price
                                                  Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.end,
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        "$currencyy${modual_calculateController.parcelModualCalculateApiModel!.calDriver![index].dropPrice ?? 0}",
                                                        style:
                                                            GoogleFonts.roboto(
                                                          color: parcelSelect ==
                                                                  index
                                                              ? theamcolor
                                                              : notifier
                                                                  .textColor,
                                                          fontSize: 17,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          letterSpacing: -0.3,
                                                        ),
                                                      ),
                                                      if (parcelSelect == index)
                                                        Container(
                                                          margin:
                                                              const EdgeInsets
                                                                  .only(top: 3),
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal: 6,
                                                                  vertical: 2),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: Colors
                                                                .green.shade500,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        5),
                                                          ),
                                                          child: Text(
                                                            'Selected',
                                                            style: GoogleFonts
                                                                .roboto(
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 9,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                            ),
                            const SizedBox(
                              height: 130,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      height: 140,
                      decoration: BoxDecoration(
                        color: notifier.containercolore,
                        // border: Border.all(color: Colors.grey.withOpacity(0.4))
                        // boxShadow: [
                        //   BoxShadow(
                        //       color: Colors.grey,
                        //       offset: Offset(0, -0.4),
                        //       blurRadius: 5),
                        // ]
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 10, right: 10),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16.0, vertical: 16),
                              child: Row(
                                children: [
                                  StatefulBuilder(builder: (context, setState) {
                                    return Expanded(
                                      child: _buildActionButton(
                                        context,
                                        label: couponname == ""
                                            ? "Coupon"
                                            : "$couponname",
                                        iconPath:
                                            'assets/images/SealPercent.png',
                                        onTap: () {
                                          setState(() {
                                            mainamount = parcelPrice.toString();
                                            if (couponadd.isEmpty) {
                                              for (int i = 0;
                                                  i <
                                                      paymentGetApiController
                                                          .paymentgetwayapi!
                                                          .couponList!
                                                          .length;
                                                  i++) {
                                                couponadd.add(false);
                                              }
                                            }
                                          });

                                          showModalBottomSheet(
                                            isScrollControlled: true,
                                            shape: const RoundedRectangleBorder(
                                              borderRadius: BorderRadius.only(
                                                topLeft: Radius.circular(30),
                                                topRight: Radius.circular(30),
                                              ),
                                            ),
                                            context: context,
                                            builder: (BuildContext context) {
                                              return StatefulBuilder(
                                                builder: (context, setState) {
                                                  TextEditingController
                                                      couponController =
                                                      TextEditingController();
                                                  // TextEditingController
                                                  //     searchController =
                                                  //     TextEditingController();

                                                  List<CouponList> couponList =
                                                      paymentGetApiController
                                                          .paymentgetwayapi!
                                                          .couponList!;
                                                  List<CouponList>
                                                      filteredCoupons =
                                                      List.from(couponList);

                                                  void filterCoupons(
                                                      String query) {
                                                    setState(() {
                                                      if (query.isEmpty) {
                                                        filteredCoupons =
                                                            List.from(
                                                                couponList);
                                                      } else {
                                                        filteredCoupons = couponList
                                                            .where((coupon) =>
                                                                (coupon.title ??
                                                                        "")
                                                                    .toLowerCase()
                                                                    .contains(query
                                                                        .toLowerCase()) ||
                                                                (coupon.code ??
                                                                        "")
                                                                    .toLowerCase()
                                                                    .contains(query
                                                                        .toLowerCase()))
                                                            .toList();
                                                      }
                                                    });
                                                  }

                                                  return FractionallySizedBox(
                                                    heightFactor:
                                                        0.8, // 👈 80% height
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          const BorderRadius
                                                              .only(
                                                        topLeft:
                                                            Radius.circular(30),
                                                        topRight:
                                                            Radius.circular(30),
                                                      ),
                                                      child: Scaffold(
                                                        backgroundColor: notifier
                                                            .containercolore,
                                                        body: Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .all(15),
                                                          child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              // Title
                                                              Text(
                                                                'Apply Coupons',
                                                                style:
                                                                    GoogleFonts
                                                                        .roboto(
                                                                  fontSize:
                                                                      20.0,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  color: Colors
                                                                      .black,
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                  height: 25.0),

                                                              // Coupon input with Apply button
                                                              TextField(
                                                                controller:
                                                                    couponController,
                                                                decoration:
                                                                    InputDecoration(
                                                                  hintText:
                                                                      'Enter Coupons code',
                                                                  hintStyle: GoogleFonts.roboto(
                                                                      color: Colors
                                                                              .grey[
                                                                          500]),
                                                                  border:
                                                                      OutlineInputBorder(
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                            10.0),
                                                                  ),
                                                                  focusedBorder:
                                                                      OutlineInputBorder(
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                            10.0),
                                                                    borderSide: BorderSide(
                                                                        color: Colors
                                                                            .blue
                                                                            .shade700,
                                                                        width:
                                                                            2.0),
                                                                  ),
                                                                  contentPadding: const EdgeInsets
                                                                      .symmetric(
                                                                      vertical:
                                                                          14.0,
                                                                      horizontal:
                                                                          16.0),
                                                                  suffixIcon:
                                                                      Padding(
                                                                    padding: const EdgeInsets
                                                                        .only(
                                                                        right:
                                                                            8.0),
                                                                    child:
                                                                        TextButton(
                                                                      onPressed:
                                                                          () {
                                                                        final coupon = paymentGetApiController
                                                                            .paymentgetwayapi!
                                                                            .couponList!
                                                                            .firstWhereOrNull(
                                                                          (c) =>
                                                                              c.code?.toLowerCase() ==
                                                                              couponController.text.toLowerCase(),
                                                                        );

                                                                        if (coupon !=
                                                                            null) {
                                                                          if (parcelPrice >=
                                                                              double.parse(coupon.minAmount.toString())) {
                                                                            setState(() {
                                                                              couponAmt = int.parse(coupon.discountAmount.toString());
                                                                              couponname = coupon.title ?? "";
                                                                              couponId = coupon.id.toString();

                                                                              // ✅ reset then highlight correct coupon
                                                                              for (int i = 0; i < couponadd.length; i++) {
                                                                                couponadd[i] = false;
                                                                              }
                                                                              final index = paymentGetApiController.paymentgetwayapi!.couponList!.indexOf(coupon);
                                                                              if (index != -1) {
                                                                                couponadd[index] = true;
                                                                              }

                                                                              parcelPrice = parcelPrice - double.parse(coupon.discountAmount.toString());
                                                                            });

                                                                            Get.back(result: {
                                                                              "coupAdded": coupon.title,
                                                                              "couponid": coupon.id.toString(),
                                                                            });
                                                                          }
                                                                        } else {
                                                                          Get.snackbar(
                                                                              "Invalid",
                                                                              "Coupon code not found",
                                                                              backgroundColor: toastSnackbarBackgroundColor,
                                                                              colorText: toastSnackbarTextColor);
                                                                        }
                                                                      },
                                                                      child:
                                                                          Text(
                                                                        'Apply',
                                                                        style: GoogleFonts
                                                                            .roboto(
                                                                          color:
                                                                              theamcolor,
                                                                          fontWeight:
                                                                              FontWeight.bold,
                                                                          fontSize:
                                                                              16,
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                                style: GoogleFonts.roboto(
                                                                    fontSize:
                                                                        16.0,
                                                                    color: Colors
                                                                        .black),
                                                              ),

                                                              const SizedBox(
                                                                  height: 30.0),

                                                              Text(
                                                                "Offers".tr,
                                                                style: GoogleFonts.roboto(
                                                                    color: notifier
                                                                        .textColor,
                                                                    fontSize:
                                                                        20),
                                                              ),
                                                              const SizedBox(
                                                                  height: 20),

                                                              Expanded(
                                                                child: ListView
                                                                    .builder(
                                                                  itemCount:
                                                                      filteredCoupons
                                                                          .length,
                                                                  itemBuilder:
                                                                      (context,
                                                                          index) {
                                                                    final coupon =
                                                                        filteredCoupons[
                                                                            index];

                                                                    return Container(
                                                                      margin: const EdgeInsets
                                                                          .only(
                                                                          bottom:
                                                                              10),
                                                                      decoration:
                                                                          BoxDecoration(
                                                                        color: notifier
                                                                            .containercolore,
                                                                        borderRadius: const BorderRadius
                                                                            .all(
                                                                            Radius.circular(15)),
                                                                        border: Border.all(
                                                                            color:
                                                                                Colors.grey.withOpacity(0.4)),
                                                                      ),
                                                                      child:
                                                                          Padding(
                                                                        padding: const EdgeInsets
                                                                            .all(
                                                                            15),
                                                                        child:
                                                                            Row(
                                                                          crossAxisAlignment:
                                                                              CrossAxisAlignment.start,
                                                                          children: [
                                                                            // Coupon details
                                                                            Column(
                                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                                              children: [
                                                                                Text(
                                                                                  coupon.title ?? "",
                                                                                  style: GoogleFonts.roboto(
                                                                                    color: notifier.textColor,
                                                                                    fontWeight: FontWeight.bold,
                                                                                    fontSize: 18,
                                                                                  ),
                                                                                ),
                                                                                const SizedBox(height: 5),
                                                                                Text(
                                                                                  coupon.subTitle ?? "",
                                                                                  style: GoogleFonts.roboto(color: Colors.grey),
                                                                                ),
                                                                                const SizedBox(height: 10),
                                                                                Row(
                                                                                  children: [
                                                                                    Text(
                                                                                      "Coupon Code: ".tr,
                                                                                      style: GoogleFonts.roboto(color: notifier.textColor),
                                                                                    ),
                                                                                    Text(
                                                                                      coupon.code ?? "",
                                                                                      style: GoogleFonts.roboto(color: theamcolor, fontWeight: FontWeight.bold),
                                                                                    ),
                                                                                  ],
                                                                                ),
                                                                                const SizedBox(height: 6),
                                                                                Text(
                                                                                  "AVAILABLE Until ${coupon.endDate.toString().split(" ").first}".tr,
                                                                                  style: GoogleFonts.roboto(color: notifier.textColor),
                                                                                ),
                                                                                const SizedBox(height: 15),
                                                                              ],
                                                                            ),
                                                                            const Spacer(),

                                                                            // Apply / Remove button
                                                                            couponadd[index] == true
                                                                                ? InkWell(
                                                                                    onTap: () {
                                                                                      setState(() {
                                                                                        couponadd[index] = false;
                                                                                        dropprice = mainamount;
                                                                                        parcelPrice = double.parse(mainamount);
                                                                                        couponname = "";
                                                                                        couponId = "";
                                                                                        Get.back(result: {
                                                                                          "coupAdded": "",
                                                                                          "couponid": "",
                                                                                        });
                                                                                      });
                                                                                    },
                                                                                    child: Container(
                                                                                      height: 45,
                                                                                      width: 100,
                                                                                      decoration: BoxDecoration(
                                                                                        color: const Color(0xFFFFE6E6),
                                                                                        borderRadius: BorderRadius.circular(30),
                                                                                      ),
                                                                                      child: Center(
                                                                                        child: Text(
                                                                                          "Remove".tr,
                                                                                          style: GoogleFonts.roboto(color: Colors.red),
                                                                                        ),
                                                                                      ),
                                                                                    ),
                                                                                  )
                                                                                : InkWell(
                                                                                    onTap: () {
                                                                                      if (parcelPrice >= double.parse(coupon.minAmount.toString())) {
                                                                                        setState(() {
                                                                                          couponAmt = int.parse(coupon.discountAmount.toString());
                                                                                          couponname = coupon.title.toString();
                                                                                          for (int i = 0; i < couponadd.length; i++) {
                                                                                            couponadd[i] = false;
                                                                                          }
                                                                                          couponadd[index] = true;
                                                                                          parcelPrice = parcelPrice - double.parse(coupon.discountAmount!);
                                                                                          couponId = coupon.id.toString();

                                                                                          Get.back(result: {
                                                                                            "coupAdded": coupon.title,
                                                                                            "couponid": coupon.id.toString(),
                                                                                          });
                                                                                        });
                                                                                      }
                                                                                    },
                                                                                    child: Container(
                                                                                      height: 45,
                                                                                      width: 100,
                                                                                      decoration: BoxDecoration(
                                                                                        color: const Color(0xFFFFE6E6),
                                                                                        borderRadius: BorderRadius.circular(30),
                                                                                      ),
                                                                                      child: Center(
                                                                                        child: Text(
                                                                                          "Apply".tr,
                                                                                          style: GoogleFonts.roboto(
                                                                                            color: double.parse(coupon.minAmount!) < double.parse(mainamount) ? theamcolor : Colors.grey,
                                                                                          ),
                                                                                        ),
                                                                                      ),
                                                                                    ),
                                                                                  ),
                                                                          ],
                                                                        ),
                                                                      ),
                                                                    );
                                                                  },
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                          ).then(
                                            (value) {
                                              if (value != null) {
                                                setState(() {
                                                  couponname =
                                                      value["coupAdded"];
                                                  couponId = value["couponid"];
                                                });
                                              }
                                            },
                                          );
                                        },
                                      ),
                                    );
                                  }),
                                  const SizedBox(width: 15.0),
                                  StatefulBuilder(builder: (context, setState) {
                                    return Expanded(
                                      child: _buildActionButton(
                                        context,
                                        label: parcel_paymentname == ''
                                            ? 'Cash'
                                            : parcel_paymentname,
                                        iconPath: 'assets/images/MoneyWavy.png',
                                        onTap: () async {
                                          final result =
                                              await showModalBottomSheet(
                                            // isDismissible: false,
                                            shape: const RoundedRectangleBorder(
                                              borderRadius: BorderRadius.only(
                                                  topLeft: Radius.circular(15),
                                                  topRight:
                                                      Radius.circular(15)),
                                            ),
                                            context: context,
                                            builder: (BuildContext context) {
                                              return StatefulBuilder(
                                                  builder: (context, setState) {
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
                                                          const EdgeInsets.only(
                                                              bottom: 10,
                                                              left: 10,
                                                              right: 10),
                                                      child: CommonButton(
                                                          containcolore:
                                                              theamcolor,
                                                          onPressed1: () {
                                                            Navigator.pop(
                                                                context,
                                                                parcel_paymentname);
                                                          },
                                                          txt1: "CONTINUE".tr,
                                                          context: context),
                                                    ),
                                                    body: Container(
                                                      // height: 450,
                                                      decoration: BoxDecoration(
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
                                                              MainAxisSize.min,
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
                                                                        "My Wallet ($currencyy$walleteamount)",
                                                                        style: GoogleFonts.roboto(
                                                                            color:
                                                                                notifier.textColor),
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
                                                                            width:
                                                                                0);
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
                                                                              paymentType = parcel_paymentname;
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
                                                                                              paymentType = parcel_paymentname;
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
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                            modual_calculateController.isLoading ||
                                    parcelCalculateApiController.isLoading
                                ? Container(
                                    height: 54,
                                    decoration: BoxDecoration(
                                      color: theamcolor,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: ElevatedButton(
                                      style: ButtonStyle(
                                        elevation:
                                            const WidgetStatePropertyAll(0),
                                        backgroundColor:
                                            MaterialStatePropertyAll(
                                                theamcolor),
                                        shape: MaterialStatePropertyAll(
                                          RoundedRectangleBorder(
                                            borderRadius: BorderRadius.all(
                                              Radius.circular(12),
                                            ),
                                          ),
                                        ),
                                      ),
                                      onPressed: null,
                                      child: const Center(
                                        child: PleaseWaitWidget(
                                            textColor: Colors.black87),
                                      ),
                                    ),
                                  )
                                : parcelSelect == -1
                                    ? CommonButton(
                                        containcolore:
                                            theamcolor.withOpacity(0.1),
                                        onPressed1: () {},
                                        context: context,
                                        txt1: "Select Vehicle")
                                    : CommonButton(
                                        containcolore: theamcolor,
                                        onPressed1: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  CourierHomeScreen(
                                                latpic: latitudepick,
                                                longpic: longitudepick,
                                                latdrop: latitudedrop,
                                                longdrop: longitudedrop,
                                                destinationlat: destinationlat,
                                                couponId: couponId,
                                                payment: payment.toString(),
                                                driverId:
                                                    parcelCalculateApiController
                                                        .parcelCalculateModel!
                                                        .driverId,
                                              ),
                                            ),
                                          );

                                          // socket.close();
                                          // showModalBottomSheet(
                                          //   context: context,
                                          //   showDragHandle: false,
                                          //   isScrollControlled: true,
                                          //   shape: const RoundedRectangleBorder(
                                          //     borderRadius:
                                          //         BorderRadius.vertical(
                                          //             top: Radius.circular(
                                          //                 30.0)),
                                          //   ),
                                          //   builder: (BuildContext context) {
                                          //     return AddReceiverDetailsBottomSheet(
                                          //       couponId: couponId,
                                          //       payment: payment.toString(),
                                          //       driverId:
                                          //           parcelCalculateApiController
                                          //               .parcelCalculateModel!
                                          //               .driverId,
                                          //     );
                                          //   },
                                          // );
                                        },
                                        context: context,
                                        txt1: "Book $parcelVehicalname")
                          ],
                        ),
                      ),
                    ),
                  ],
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
              onTap: (latLng) {},
              zoomGesturesEnabled: true,
              onMapCreated: (controller) {
                controller.setMapStyle(themeForMap);
                _onMapCreated(controller);
              },
              markers: Set<Marker>.of(markers.values),
              polylines: Set<Polyline>.of(polylines.values),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 15, top: 40),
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
                    height: 24,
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
                  style: GoogleFonts.roboto(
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
          style: GoogleFonts.roboto(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: isDefault == true ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }
}
