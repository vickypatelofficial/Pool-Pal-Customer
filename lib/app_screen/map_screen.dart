// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/choose_ride_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:lottie/lottie.dart' as lottie;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:poolpal/api_code/coupon_payment_api_contoller.dart';
import 'package:poolpal/api_code/home_controller.dart';
import 'package:poolpal/api_code/upcoming_request_controller.dart';
import 'package:poolpal/api_code_goods/modual_calculate_api_controller.dart';
import 'package:poolpal/api_code_goods/notification_service.dart';
import 'package:poolpal/api_code_goods/parcel_add_vehical_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_calculate_api_controller.dart';
import 'package:poolpal/app_screen/car_pooling/widget/add_details_widget.dart';
import 'package:poolpal/app_screen/details_screen.dart';
import 'package:poolpal/app_screen/faq_screen_new.dart';
import 'package:poolpal/app_screen/goods_ride_options.dart';
import 'package:poolpal/app_screen/home_screen.dart';
import 'package:poolpal/app_screen/my_ride_new_screen.dart';
import 'package:poolpal/app_screen/notification_screen_new.dart';
import 'package:poolpal/app_screen/pagelist_description.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/app_screen/profile_screen.dart';
import 'package:poolpal/app_screen/refer_and_earn.dart';
import 'package:poolpal/app_screen/refer_earn_screen.dart';
import 'package:poolpal/app_screen/ride_option_content.dart'
    hide PaymentSelectionContent;
import 'package:poolpal/app_screen/top_up_screen.dart';
import 'package:poolpal/auth_screen/login_screen.dart';
import 'dart:ui' as ui;
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/api_code/vihical_ride_cancel.dart';
import 'package:poolpal/common_code/please_wait_widget.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/widgets/map_skeleton_loader.dart';
import 'package:poolpal/api_code/vihical_ride_complete_order_api_controller.dart'
    show ridecompleterequestid;
import 'package:poolpal/common_code/common_flow_screen.dart';
import 'package:poolpal/common_code/common_parcel_flow_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';
import 'package:poolpal/common_code/upcoming_parcel_widget.dart';
import 'package:poolpal/common_code/upcoming_widget.dart';
import 'package:poolpal/parcel_screens/parcel_home_screen.dart';
import 'package:poolpal/timer_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';
import '../api_code/add_vehical_api_controller.dart';
import '../api_code/calculate_api_controller.dart';
import '../api_code/delete_api_controller.dart';
import '../api_code/home_map_api_controller.dart';
import '../api_code/home_wallet_api_controller.dart';
import '../api_code/login_controller.dart';
import '../api_code/modual_calculate_api_controller.dart';
import '../api_code/pagelist_api_controller.dart';
import '../api_code/remove_request.dart';
import '../api_code/resend_request_api_controller.dart';
import '../api_code/timeout_request_api_controller.dart';
import '../api_code/vihical_calculate_api_controller.dart';
import '../api_code/vihical_information.dart';
import '../auth_screen/onbording_screen.dart';
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as IO;

import '../common_code/push_notification.dart';
// Socket globals live in socket_service.dart — re-exported here so existing
// imports of map_screen.dart continue to work without changes.
export '../common_code/socket_service.dart';
import 'counter_bottom_sheet.dart';
import 'driver_list_screen.dart';
import 'driver_startride_screen.dart';
import 'faq_screen.dart';
import 'language_screen.dart';
import 'my_ride_screen.dart';
import 'notification_screen.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';

bool buttontimer = false;

bool darkMode = false;
num priceyourfare = 0;
bool isControllerDisposed = false;
bool isanimation = false;
String mid = "";
String mroal = "";
int select1 = 0;
String globalcurrency = "";
List vehicle_bidding_driver = [];
List vehicle_bidding_secounde = [];
num walleteamount = 0.00;

var lathomecurrent;
var longhomecurrent;

AnimationController? controller;
late Animation<Color?> colorAnimation;

int durationInSeconds = 0;

class RefreshData {
  final bool shouldRefresh;
  RefreshData(this.shouldRefresh);
}

/* ── MapScreen widget — not used in app, kept for reference ──
class MapScreen extends StatefulWidget {
  final bool selectvihical;
  const MapScreen({super.key, required this.selectvihical});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final List<LatLng> vihicallocations = [];
  final List<String> _iconPaths = [];
  final List<String> _iconPathsbiddingon = [];
  final List<LatLng> vihicallocationsbiddingon = [];
  List<PointLatLng> _dropOffPoints = [];
  List<bool> couponadd = [];

  String themeForMap = "";

  UpcomingRequestController upcomingRequestController =
      Get.find<UpcomingRequestController>();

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

  bool isLoad = false;

  bool light = false;
  String biddautostatus = "false";
  bool switchValue = false;
  int toast = 0;
  int payment = 0;
  String paymentname = "";
  String selectedOption = "";
  String selectBoring = "";
  int couponAmt = 0;
  String couponId = "";
  String couponname = "";
  String mainamount = "";

  var lathome;
  var longhome;
  var addresshome;
  var decodeUid;
  var userid;
  var currencyy;
  String username = "";

  String? userId;

  final DraggableScrollableController sheetController =
      DraggableScrollableController();
  ResendRequestApiController resendRequestApiController =
      Get.put(ResendRequestApiController());
  RemoveRequest removeRequest = Get.put(RemoveRequest());
  TimeoutRequestApiController timeoutRequestApiController =
      Get.put(TimeoutRequestApiController());

  HomeApiController homeApiController = Get.put(HomeApiController());
  DeleteAccount deleteAccount = Get.put(DeleteAccount());
  PaymentGetApiController paymentGetApiController =
      Get.put(PaymentGetApiController());
  HomeMapController homeMapController = Get.put(HomeMapController());
  CalculateController calculateController = Get.put(CalculateController());

  // Module calculate
  Modual_CalculateController modual_calculateController =
      Get.put(Modual_CalculateController());
  ParcelModualCalculateController parcelModualCalculateController =
      Get.put(ParcelModualCalculateController());

  // Vehicle calculate
  VihicalCalculateController vihicalCalculateController =
      Get.put(VihicalCalculateController());
  ParcelCalculateApiController parcelCalculateApiController =
      Get.put(ParcelCalculateApiController());

  // Vehicle request
  AddVihicalCalculateController addVihicalCalculateController =
      Get.put(AddVihicalCalculateController());
  ParcelAddVehicalCalculateController parcelAddVehicalCalculateController =
      Get.put(ParcelAddVehicalCalculateController());

  HomeWalletApiController homeWalletApiController =
      Get.put(HomeWalletApiController());
  VihicalInformationApiController vihicalInformationApiController =
      Get.put(VihicalInformationApiController());
  GlobalDriverAcceptClass globalDriverAcceptClass =
      Get.put(GlobalDriverAcceptClass());
  GlobalParcelDriverAcceptClass globalParcelDriverAcceptClass =
      Get.put(GlobalParcelDriverAcceptClass());
  TextEditingController amountcontroller = TextEditingController();

  // socate code

  socketConnect() async {
    // Prevent double-connect (may be called from cached GPS and fresh GPS)
    if (socketInitialized) return;

    SharedPreferences preferences = await SharedPreferences.getInstance();
    var uid = preferences.getString("userLogin");

    // Check if user is logged in before connecting socket
    if (uid == null || uid.isEmpty) {
      print("[socket] User not logged in - cannot connect socket");
      return;
    }

    try {
      decodeUid = jsonDecode(uid);
      userid = decodeUid['id'];
      username = decodeUid["name"] ?? "";
      useridgloable = decodeUid['id'];
      userId = decodeUid['id'].toString();
      parcel_useridgloable = decodeUid['id'].toString();

      print("++++:---  $userid");
      print("++ currencyy ++:---  $currencyy");

      if (!mounted) return;
      setState(() {});

      socket = IO.io(Config.imageurl, <String, dynamic>{
        'autoConnect': false,
        'transports': ['websocket'],
      });
      socketInitialized = true;
      socket.connect();

      // Clear any stacked connect/disconnect/error listeners before adding ours
      socket.off('connect');
      socket.off('disconnect');
      socket.off('connect_error');

      socket.onConnect((_) {
        print('[socket] Connected');
      });

      _connectSocket();
    } catch (e, stackTrace) {
      print("[socket] Error in socketConnect: $e");
      print("[socket] Error in socketConnect: $stackTrace");
    }
  }

  _connectSocket() async {
    setState(() {});
    SharedPreferences preferences = await SharedPreferences.getInstance();

    // Clear ALL stacked listeners before re-adding to prevent duplicate handlers
    socket.off('connect');
    socket.off('disconnect');
    socket.off('connect_error');
    socket.off('Ride_Complete_Notify');
    socket.off('Vehicle_Ride_Start_End$useridgloable');
    socket.off('home');
    socket.off('home_error');
    socket.off('Driver_location_On');
    socket.off('Drive_location_Off');
    socket.off('Driver_location_Update');
    socket.off('acceptvehrequest$useridgloable');
    socket.off('accept_parcel_delivery$parcel_useridgloable');

    socket.onConnect((data) {
      print('[socket] Connection established Connected map screen');
      // Re-join room on every connect/reconnect so New_Chat events keep arriving
      socket.emit("join_customer_room", {"customer_id": userid});
    });
    socket.onConnectError(
        (data) => print('[socket] Connect Error map screen: $data'));
    socket.onDisconnect(
        (data) => print('[socket] Socket.IO server disconnected map screen'));

    socket.onAny((event, dynamic data) {
      print("[socket] 🔵 Event Name: $event");
      print("[socket] 🟢 Event Data: $data");
    });

    // Ride_Complete_Notify = status 8 (fully settled) — show rating then go home
    socket.on('Ride_Complete_Notify', (data) {
      debugPrint(
          'MapScreen: Received Ride_Complete_Notify (status 8) — going home: $data');
      if (!_isInForeground || !mounted) return; // Skip UI work while backgrounded
      if (Get.isBottomSheetOpen == true) Get.back();
      // cart_id = actual ride request_id; "request_id" in payload = order table ID
      final requestId = data?["cart_id"]?.toString() ??
          data?["request_id"]?.toString() ??
          ridecompleterequestid;
      final dId = data?["d_id"]?.toString() ??
          data?["driver_id"]?.toString() ??
          driver_id;
      debugPrint(
          'Ride_Complete_Notify — using requestId: $requestId, dId: $dId');
      // Navigate home first, then show rating sheet on top
      Get.offAll(() => BottomNavBarScreen(selectvihical: false));
      Future.delayed(const Duration(milliseconds: 500), () {
        // Re-assign just before showing — API calls may have overwritten the globals
        ridecompleterequestid = requestId;
        driver_id = dId;
        if (requestId.isNotEmpty)
          rateBottomSheet(requestId: requestId, driverId: dId);
      });
    });

    // When ride starts (status 5/6), patch the local upcoming list so the
    // widget stays visible — backend "upcoming" API excludes active rides.
    socket.on('Vehicle_Ride_Start_End$useridgloable', (data) {
      final status = data["status"]?.toString() ?? "";
      if (status == "5" || status == "6") {
        final rideId = data["request_id"]?.toString() ?? "";
        final list = upcomingRequestController
            .allRequestDataModelupcoming.value?.reuqestList;
        if (list != null && rideId.isNotEmpty) {
          final idx = list.indexWhere((r) => r.id.toString() == rideId);
          if (idx != -1) {
            list[idx].status = status;
            // Trigger Obx rebuild
            upcomingRequestController.allRequestDataModelupcoming.refresh();
          }
        }
      }
    });

    homeApiController
        .homeApi(
            uid: userid.toString(),
            lat: lathome.toString(),
            lon: longhome.toString())
        .then((value) {
      if (value == null ||
          homeApiController.homeapimodel == null ||
          homeApiController.homeapimodel!.categoryList == null ||
          homeApiController.homeapimodel!.categoryList!.isEmpty) {
        if (mounted) setState(() {});
        return;
      }
      mid = homeApiController.homeapimodel!.categoryList![0].id.toString();
      mroal = homeApiController.homeapimodel!.categoryList![0].role.toString();
      var currency = preferences.getString("currenci");
      currencyy = currency != null ? jsonDecode(currency) : "₹";
      globalcurrency = currencyy;

      if (homeApiController.homeapimodel!.runnigRide!.isEmpty) {
      } else {
        pickupcontroller.text = homeApiController
            .homeapimodel!.runnigRide![0].pickAdd!.title
            .toString();
        dropcontroller.text = homeApiController
            .homeapimodel!.runnigRide![0].dropAdd!.title
            .toString();
        latitudepick = double.parse(homeApiController
            .homeapimodel!.runnigRide![0].pickLatlon!.latitude
            .toString());
        longitudepick = double.parse(homeApiController
            .homeapimodel!.runnigRide![0].pickLatlon!.longitude
            .toString());
        latitudedrop = double.parse(homeApiController
            .homeapimodel!.runnigRide![0].dropLatlon!.latitude
            .toString());
        longitudedrop = double.parse(homeApiController
            .homeapimodel!.runnigRide![0].dropLatlon!.longitude
            .toString());
        maximumfare =
            homeApiController.homeapimodel!.runnigRide![0].maximumFare;
        minimumfare =
            homeApiController.homeapimodel!.runnigRide![0].minimumFare;
        dropprice =
            homeApiController.homeapimodel!.runnigRide![0].price.toString();
        priceyourfare = homeApiController.homeapimodel!.runnigRide![0].price!;
        request_id =
            homeApiController.homeapimodel!.runnigRide![0].id.toString();

        picktitle = homeApiController
            .homeapimodel!.runnigRide![0].pickAdd!.title
            .toString();
        picksubtitle = homeApiController
            .homeapimodel!.runnigRide![0].pickAdd!.subtitle
            .toString();

        droptitle = homeApiController
            .homeapimodel!.runnigRide![0].dropAdd!.title
            .toString();
        dropsubtitle = homeApiController
            .homeapimodel!.runnigRide![0].dropAdd!.subtitle
            .toString();

        tot_hour =
            homeApiController.homeapimodel!.runnigRide![0].totHour.toString();
        tot_time =
            homeApiController.homeapimodel!.runnigRide![0].totMinute.toString();
        tot_secound = "0";

        calculateController
            .calculateApi(
                context: context,
                uid: useridgloable.toString(),
                mid: mid,
                mrole: mroal,
                pickup_lat_lon: "$latitudepick,$longitudepick",
                drop_lat_lon: "$latitudedrop,$longitudedrop",
                drop_lat_lon_list: onlypass)
            .then(
          (value) {
            print("CALCULATE DATA LOAD");
            calculateController.calCulateModel!.offerExpireTime = int.parse(
                homeApiController.homeapimodel!.runnigRide![0].increasedTime
                    .toString());
            calculateController.calCulateModel!.driverId =
                homeApiController.homeapimodel!.runnigRide![0].dId;
            isanimation = true;
            loadertimer = true;
            offerpluse = false;

            // ---------------------------------------------------------------------------------------------------------

            mid =
                homeApiController.homeapimodel!.categoryList![0].id.toString();
            mroal = homeApiController.homeapimodel!.categoryList![0].role
                .toString();
            print("*****mid*-**:::::------$mid");
            _iconPaths.clear();
            vihicallocations.clear();
            _iconPathsbiddingon.clear();
            vihicallocationsbiddingon.clear();

            pickupcontroller.text.isEmpty || dropcontroller.text.isEmpty
                ? markers.clear()
                : "";
            pickupcontroller.text.isEmpty || dropcontroller.text.isEmpty
                ? fun().then((value) {
                    if (mounted) setState(() {});
                    getCurrentLatAndLong(lathome, longhome);
                  })
                : "";

            pickupcontroller.text.isEmpty || dropcontroller.text.isEmpty
                ? homeMapController
                    .homemapApi(
                        mid: mid,
                        lat: lathome.toString(),
                        lon: longhome.toString())
                    .then(
                    (value) {
                      if (!mounted) return;
                      setState(() {});
                      print("///:---  ${value["Result"]}");

                      if (value["Result"] == false) {
                        if (mounted) {
                          setState(() {
                            vihicallocations.clear();
                            markers.clear();
                            _addMarkers();
                            fun().then((value) {
                              if (mounted) setState(() {});
                              getCurrentLatAndLong(lathome, longhome);
                            });
                            print("***if condition+++:---  $vihicallocations");
                          });
                        }
                      } else {
                        if (mounted) setState(() {});
                        for (int i = 0;
                            i < homeMapController.homeMapApiModel!.list!.length;
                            i++) {
                          vihicallocations.add(LatLng(
                              double.parse(homeMapController
                                  .homeMapApiModel!.list![i].latitude
                                  .toString()),
                              double.parse(homeMapController
                                  .homeMapApiModel!.list![i].longitude
                                  .toString())));
                          _iconPaths.add(Config.fullImageUrl(homeMapController
                              .homeMapApiModel!.list![i].image));
                        }
                        _addMarkers();
                      }

                      print("******-**:::::------$vihicallocations");
                    },
                  )
                : homeMapController
                    .homemapApi(
                        mid: mid,
                        lat: lathome.toString(),
                        lon: longhome.toString())
                    .then(
                    (value) {
                      if (!mounted) return;
                      setState(() {});
                      print("///:---  ${value["Result"]}");

                      if (value["Result"] == false) {
                        if (mounted) {
                          setState(() {
                            vihicallocationsbiddingon.clear();
                            markers.clear();
                            _addMarkers2();
                            print(
                                "***if condition+++:---  $vihicallocationsbiddingon");
                          });
                        }
                      } else {
                        if (mounted) setState(() {});
                        for (int i = 0;
                            i < homeMapController.homeMapApiModel!.list!.length;
                            i++) {
                          vihicallocationsbiddingon.add(LatLng(
                              double.parse(homeMapController
                                  .homeMapApiModel!.list![i].latitude
                                  .toString()),
                              double.parse(homeMapController
                                  .homeMapApiModel!.list![i].longitude
                                  .toString())));
                          _iconPathsbiddingon.add(Config.fullImageUrl(
                              homeMapController
                                  .homeMapApiModel!.list![i].image));
                        }
                      }

                      print("******-**:::::------$vihicallocationsbiddingon");
                    },
                  );

            calculateController
                .calculateApi(
                    context: context,
                    uid: userid.toString(),
                    mid: mid,
                    mrole: mroal,
                    pickup_lat_lon: "$latitudepick,$longitudepick",
                    drop_lat_lon: "$latitudedrop,$longitudedrop",
                    drop_lat_lon_list: onlypass)
                .then(
              (value) {
                if (!mounted) return;
                dropprice = 0;
                minimumfare = 0;
                maximumfare = 0;

                if (value["Result"] == true) {
                  tot_hour = value["tot_hour"].toString();
                  tot_time = value["tot_minute"].toString();

                  vihicalimage = value["vehicle"]["map_img"].toString();
                  vihicalname = value["vehicle"]["name"].toString();

                  setState(() {});
                  Buttonpresebottomshhet();
                } else {
                  amountresponse = "false";
                  responsemessage = value["message"]?.toString() ?? "";

                  setState(() {});
                }
              },
            );
          },
        );
      }
    });

    socket.on('home', (messaj) {
      if (!_isInForeground || !mounted) return;
      print("++++++++++ :---  $messaj");
      print("Vehicle is of type: ${messaj.runtimeType}");
      print("Vehicle keys: ${messaj.keys}");
      homeApiController
          .homeApi(
              uid: messaj['uid'].toString(),
              lat: messaj['lat'].toString(),
              lon: messaj['lon'].toString())
          .then(
        (value) {
          mid = homeApiController.homeapimodel!.categoryList![0].id.toString();
          mroal =
              homeApiController.homeapimodel!.categoryList![0].role.toString();
        },
      );
    });

    socket.on('home_error', (errorData) {
      print("Received a server error for home event: $errorData");
      // Show a user-friendly message, like a Snackbar or Toast
      // For example: "Sorry, something went wrong. Please try again."
    });

    List zonelist = [];

    socket.on("Driver_location_On", (Driver_location_On) async {
      if (!_isInForeground || !mounted) return;
      print("++++++ Driver_location_On ++++ :---  $Driver_location_On");

      zonelist = Driver_location_On["zone_list"] ?? [];

      if (zonelist.contains(homeMapController.homeMapApiModel?.zoneId)) {
        LatLng postion = LatLng(double.parse(Driver_location_On["latitude"]),
            double.parse(Driver_location_On["longitude"]));
        final Uint8List markIcon = await getNetworkImage(
            Config.fullImageUrl(Driver_location_On["image"]),
            targetWidth: 80,
            targetHeight: 80);
        MarkerId markerId = MarkerId(Driver_location_On["id"].toString());
        Marker marker = Marker(
          markerId: markerId,
          icon: BitmapDescriptor.fromBytes(markIcon),
          position: postion,
        );
        markers[markerId] = marker;
        setState(() {});

        // Poline Marker Update Code

        final markerId1 = MarkerId(Driver_location_On["id"].toString());
        final marker1 = Marker(
          markerId: markerId1,
          position: postion,
          icon: BitmapDescriptor.fromBytes(markIcon),
        );
        markers11[markerId1] = marker1;
      } else {
        print("<<<<<<<<<<else>>>>>>>>>>>> $zonelist");
      }
    });

    socket.on("Drive_location_Off", (Drive_location_Off) {
      if (!_isInForeground || !mounted) return;
      print("++++++ Drive_location_Off ++++ :---  $Drive_location_Off");

      zonelist = Drive_location_Off["zone_list"] ?? [];
      MarkerId markerId = MarkerId(Drive_location_Off["id"].toString());
    });

    socket.on("Driver_location_Update", (Driver_location_Update) async {
      if (!_isInForeground || !mounted) return;
      print("++++++ Driver_location_Update ++++ :---  $Driver_location_Update");

      LatLng postion = LatLng(double.parse(Driver_location_Update["latitude"]),
          double.parse(Driver_location_Update["longitude"]));
      final Uint8List markIcon = await getNetworkImage(
          Config.fullImageUrl(Driver_location_Update["image"]),
          targetWidth: 80,
          targetHeight: 80);

      if (!mounted) return;

      MarkerId markerId = MarkerId(Driver_location_Update["id"].toString());
      Marker marker = Marker(
        markerId: markerId,
        icon: BitmapDescriptor.fromBytes(markIcon),
        position: postion,
      );
      markers[markerId] = marker;
      if (markers.containsKey(markerId)) {
        final Marker oldMarker = markers[markerId]!;
        final Marker updatedMarker = oldMarker.copyWith(
          positionParam: postion,
        );
        markers[markerId] = updatedMarker;
        if (mounted) setState(() {});
      }

      // Poline Marker Update Code

      final markerId1 = MarkerId(Driver_location_Update["id"].toString());
      final marker1 = Marker(
        markerId: markerId1,
        position: postion,
        icon: BitmapDescriptor.fromBytes(markIcon),
      );
      markers11[markerId1] = marker1;
      if (markers11.containsKey(markerId1)) {
        final Marker oldMarker = markers11[markerId1]!;
        final Marker updatedMarker = oldMarker.copyWith(
          positionParam: postion,
        );
        markers11[markerId1] = updatedMarker;
        if (mounted) setState(() {});
      }
    });

    socket.on('acceptvehrequest$useridgloable', (acceptvehrequest) {
      print("++++++ /acceptvehrequest map/ ++++ :---  $acceptvehrequest");
      if (!_isInForeground || !mounted) {
        // Queue the event — it will be processed when the app resumes
        _pendingAcceptEvent = Map<String, dynamic>.from(acceptvehrequest);
        _pendingAcceptIsParcel = false;
        return;
      }
      _handleAcceptEvent(Map<String, dynamic>.from(acceptvehrequest),
          isParcel: false);
    });

    socket.on('accept_parcel_delivery$parcel_useridgloable',
        (acceptvehrequest) {
      print(
          "++++++ /parcel acceptvehrequest map/ ++++ :---  $acceptvehrequest");
      if (!_isInForeground || !mounted) {
        // Queue the event — it will be processed when the app resumes
        _pendingAcceptEvent = Map<String, dynamic>.from(acceptvehrequest);
        _pendingAcceptIsParcel = true;
        return;
      }
      _handleAcceptEvent(Map<String, dynamic>.from(acceptvehrequest),
          isParcel: true);
    });
  }

  Timer? timer;

  bool isTimerRunning = false;

  void startTimer() {
    if (isTimerRunning) return; // Prevent multiple timers from starting

    isTimerRunning = true;
  }

  void cancelTimer() {
    print("object hjhjhjhjjhjhhjhjhj");
    if (isTimerRunning && timer != null) {
      timer!.cancel();
      timer = null;
      isTimerRunning = false; // Mark timer as not running
      print("Timer canceled");
    } else {
      // Timer was never initialized, just mark as not running
      isTimerRunning = false;
    }
  }

  requesttime() {
    durationInSeconds = int.parse(
        calculateController.calCulateModel!.offerExpireTime.toString());
    print("DURATION IN SECOUNDE : - ${durationInSeconds}");

    startTimer();

    isControllerDisposed = false;
    controller = AnimationController(
      vsync: this,
      duration: Duration(
        seconds: int.parse(
          calculateController.calCulateModel!.offerExpireTime.toString(),
        ),
      ),
    );

    colorAnimation = ColorTween(
      begin: Colors.blue,
      end: Colors.green,
    ).animate(controller!);

    print('Animation Duration: ${durationInSeconds} seconds');

    controller!.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        print("Timer finished!");

        if (isControllerDisposed) {
          print(
              "Controller has already been disposed. Skipping further actions.");
          return; // Avoid executing further actions if the controller is disposed
        }
        // Use post-frame callback to safely access the context
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            // Open bottom sheet when animation is completed
            cancelTimer();
            print("Timer finished 111 !");
            isanimation = false;

            setState(() {});
            Get.back();
            timeoutRequestApiController
                .timeoutrequestApi(
                    uid: userid.toString(), request_id: request_id.toString())
                .then(
              (value) {
                print("*****value data******:--- $value");
                print("*****value data******:--- ${value["driverid"]}");
              },
            );
          }
        });
      } else {}
    });

    controller!.forward();
  }

  pagelistApiController pagelistcontroller = Get.put(pagelistApiController());

  late StreamSubscription subscription;
  bool isDeviceConnected = false;
  bool isAlertSet = false;

  // Initialize user data from SharedPreferences
  Future<void> _initializeUserData() async {
    try {
      SharedPreferences preferences = await SharedPreferences.getInstance();
      var uid = preferences.getString("userLogin");
      var currency = preferences.getString("currenci");

      if (uid != null && uid.isNotEmpty) {
        decodeUid = jsonDecode(uid);
        userid = decodeUid['id'];
        username = decodeUid["name"];
        useridgloable = decodeUid['id'];
        userId = decodeUid['id'].toString();
        parcel_useridgloable = decodeUid['id'].toString();
        print("User initialized: $userid");
      } else {
        print("User not logged in - userid not initialized");
      }

      if (currency != null && currency.isNotEmpty) {
        currencyy = jsonDecode(currency);
        globalcurrency = currencyy;
      }
    } catch (e) {
      print("Error initializing user data: $e");
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Note: Removed aggressive sheet-closing loop that was dismissing
    // intentional bottom sheets (e.g. no-rides sheet) on map screen init.

    // Clear leftover pickup/drop globals from a previous (cancelled) booking so
    // the home map doesn't show route markers when there is no active ride.
    // These will be repopulated by homeApi if a running ride exists.
    if (widget.selectvihical == false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        pickupcontroller.clear();
        dropcontroller.clear();
      });
      latitudepick = 0.0;
      longitudepick = 0.0;
      latitudedrop = 0.0;
      longitudedrop = 0.0;
      markers11.clear();
      polylines11.clear();
    }

    getConnectivity();
    _checkNotificationPermission();

    if (widget.selectvihical == true) {
      select1 = 0;
      if (mid.toString().isNotEmpty &&
          latitudepick != 0.0 &&
          longitudepick != 0.0) {
        calculateController
            .calculateApi(
                context: context,
                uid: useridgloable.toString(),
                mid: mid,
                mrole: mroal,
                pickup_lat_lon: "$latitudepick,$longitudepick",
                drop_lat_lon: "$latitudedrop,$longitudedrop",
                drop_lat_lon_list: onlypass)
            .then((value) {
          if (!mounted) return;
          dropprice = 0;
          minimumfare = 0;
          maximumfare = 0;
          if (value["Result"] == true) {
            amountresponse = "true";
            dropprice = value["drop_price"];
            minimumfare = value["vehicle"]["minimum_fare"];
            maximumfare = value["vehicle"]["maximum_fare"];
            responsemessage = value["message"];
            tot_hour = value["tot_hour"].toString();
            tot_time = value["tot_minute"].toString();
            vehicle_id = value["vehicle"]["id"].toString();
            vihicalrice = double.parse(value["drop_price"].toString());
            totalkm = double.parse(value["tot_km"].toString());
            tot_secound = "0";
            vihicalimage = value["vehicle"]["map_img"].toString();
            vihicalname = value["vehicle"]["name"].toString();
            if (mounted) setState(() {});
          } else {
            amountresponse = "false";
            responsemessage = value["message"]?.toString() ?? "";
            if (mounted) setState(() {});
          }
        });
      }
    }

    if (controller == null || !controller!.isAnimating) {
      print("DURATION SECOUNDE : - ${durationInSeconds}");
      controller = AnimationController(
        duration: Duration(seconds: durationInSeconds),
        vsync: this,
      );
    }

    mapThemeStyle(context: context);
    isControllerDisposed = false;
    plusetimer = "";

    // Wait for user data to be initialized before making API calls
    _initializeUserData().then((_) {
      if (useridgloable == null) return;

      // Fire homeApi immediately — don't wait for GPS. The category list
      // (which controls the skeleton loader) doesn't need an accurate
      // lat/lon. We'll re-call homeApi with real GPS coords once available
      // via socketConnect → _connectSocket.
      homeApiController
          .homeApi(
              uid: useridgloable.toString(),
              lat: (lathome ?? 0.0).toString(),
              lon: (longhome ?? 0.0).toString())
          .then((value) {
        if (value == null ||
            homeApiController.homeapimodel == null ||
            homeApiController.homeapimodel!.categoryList == null ||
            homeApiController.homeapimodel!.categoryList!.isEmpty) {
          if (mounted) setState(() {});
          return;
        }
        mid = homeApiController.homeapimodel!.categoryList![0].id.toString();
        mroal =
            homeApiController.homeapimodel!.categoryList![0].role.toString();
        if (mounted) setState(() {});
      });

      // Fire all non-GPS-dependent APIs immediately in parallel.
      // paymentlistApi, upcoming, and wallet don't need lathome/longhome.
      Future.wait([
        upcomingRequestController
            .upcomingRequestApi(uid: useridgloable.toString())
            .then((_) {
          // On startup: silently cancel any status-0 request whose search
          // timer already elapsed (e.g. app was killed mid-search)
          _cancelElapsedSearchRequests();
        }),
        upcomingRequestController.upcomingParcelRequestApi(
            uid: useridgloable.toString()),
        homeWalletApiController.homwwalleteApi(
            uid: useridgloable.toString(), context: context),
        paymentGetApiController.paymentlistApi(context).then((_) {
          final paymentList =
              paymentGetApiController.paymentgetwayapi?.paymentList;
          if (paymentList == null || paymentList.isEmpty) return;
          final defaultId = int.tryParse(paymentGetApiController
                  .paymentgetwayapi?.defaultPayment
                  .toString() ??
              '');
          for (int i = 1; i < paymentList.length; i++) {
            if (defaultId != null && defaultId == paymentList[i].id) {
              if (mounted) {
                setState(() {
                  payment = paymentList[i].id!;
                  paymentname = paymentList[i].name!;
                });
              }
              break;
            }
          }
        }),
      ]);

    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });

    // fun() sets lathome/longhome as soon as GPS resolves, then fires
    // reverse-geocoding concurrently. socketConnect → homeApi can start
    // immediately after GPS without waiting for the address lookup.
    fun().then((_) {
      if (!mounted) return;
      setState(() {});
      socketConnect();
    });
  }

  bool _appWasBackgrounded = false;

  /// True when the app is in the foreground. Socket event handlers that touch
  /// the UI (setState, navigation, dialogs) MUST check this before proceeding.
  bool _isInForeground = true;

  /// Holds a pending accept event that arrived while the app was backgrounded
  /// so it can be processed once the user returns.
  Map<String, dynamic>? _pendingAcceptEvent;
  bool _pendingAcceptIsParcel = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _appWasBackgrounded = true;
      _isInForeground = false;
      appInForeground = false;
    } else if (state == AppLifecycleState.resumed) {
      _isInForeground = true;
      appInForeground = true;
      if (_appWasBackgrounded) {
        _appWasBackgrounded = false;

        // Reconnect socket if it was disconnected while backgrounded
        if (socketInitialized && !socket.connected) {
          socket.connect();
        }

        // Process any accept event that arrived while backgrounded
        if (_pendingAcceptEvent != null) {
          final event = _pendingAcceptEvent!;
          final isParcel = _pendingAcceptIsParcel;
          _pendingAcceptEvent = null;
          _pendingAcceptIsParcel = false;
          _handleAcceptEvent(event, isParcel: isParcel);
        }
        // Auto-navigation into DriverDetailScreen on resume is intentionally
        // disabled — the user wants to stay on home and reopen the ride
        // manually via the upcoming widget card.
      }
    }
  }

  bool _isCheckingActiveRide = false;
  void _checkAndNavigateActiveRide() async {
    if (_isCheckingActiveRide) return; // Prevent overlapping calls
    if (!mounted || useridgloable == null || isDriverDetailScreenOpen) return;
    _isCheckingActiveRide = true;
    try {

    // Fetch fresh data and wait for it to fully load before doing anything.
    await upcomingRequestController.upcomingRequestApi(
        uid: useridgloable.toString());
    if (!mounted) return;

    final upcomingData =
        upcomingRequestController.allRequestDataModelupcoming.value;
    if (upcomingData?.reuqestList == null) return;

    // Auto-cancel any status-0 (still searching) requests whose search timer
    // elapsed or has no saved start time (stale/killed session).
    for (final r in upcomingData!.reuqestList!) {
      if (r.status?.toString() != '0') continue;
      final reqId = r.id.toString();
      final elapsed = await getSearchElapsedSeconds(requestId: reqId);
      final shouldCancel = elapsed == null || elapsed >= searchTotalSeconds;
      if (shouldCancel) {
        clearSearchStart();
        try {
          await removeRequest.removeApi(
              uid: useridgloable.toString(), silent: true);
          socket.emit('AcceRemoveOther', {
            'requestid': reqId,
            'driverid': r.dId,
          });
        } catch (_) {}
        // Request was auto-cancelled — go back to home screen
        Get.offAll(() => BottomNavBarScreen());
        return;
      }
    }

    if (!mounted) return;

    // Active rides: statuses 1-6 only.
    // Status 0 = still searching — never navigate to DriverDetailScreen for it
    // (d_id in status-0 is the list of drivers the request was SENT to, not
    //  an accepted driver — calling vehicle_driver_detail returns 404).
    final activeRides = upcomingData.reuqestList!.where((r) {
      final s = r.status?.toString() ?? '';
      return s == '1' ||
          s == '2' ||
          s == '3' ||
          s == '4' ||
          s == '5' ||
          s == '6';
    }).toList();
    if (activeRides.isEmpty) return;
    final activeRide = activeRides.first;
    final s = activeRide.status?.toString() ?? '';

    // Seed globals
    driver_id = activeRide.dId.toString();
    request_id = activeRide.id.toString();
    picktitle = activeRide.pickup?.title ?? '';
    picksubtitle = activeRide.pickup?.subtitle ?? '';
    droptitle = activeRide.drop?.title ?? '';
    dropsubtitle = activeRide.drop?.subtitle ?? '';
    vihicalrice = double.tryParse(activeRide.price.toString()) ?? 0;
    if (s == '3') otpstatus = true;
    if (s == '5' || s == '6') timervarable = true;

    globalDriverAcceptClass.driverdetailfunction(
      lat: double.tryParse(activeRide.pickup?.latitude ?? '') ?? 0,
      long: double.tryParse(activeRide.pickup?.longitude ?? '') ?? 0,
      d_id: activeRide.dId.toString(),
      request_id: activeRide.id.toString(),
      context: context,
      skipGetBack: true,
    );
    } finally {
      _isCheckingActiveRide = false;
    }
  }

  /// Processes a driver-accept socket event. Called immediately when in the
  /// foreground, or deferred and called on resume if the app was backgrounded.
  void _handleAcceptEvent(Map<String, dynamic> acceptvehrequest,
      {required bool isParcel}) {
    socket.close();

    print(
        "++++++ /${isParcel ? 'parcel ' : ''}acceptvehrequest map/ ++++ :---  $acceptvehrequest");
    print("acceptvehrequest is of type map: ${acceptvehrequest.runtimeType}");
    isanimation = false;
    isControllerDisposed = true;
    if (controller != null && controller!.isAnimating) {
      print("vgvgvgvgvgvgvgvgvgvgv");
      controller!.dispose();
    }

    loadertimer = true;

    try {
      if (isParcel) {
        parcelPrice = double.parse(amountcontroller.text);
      } else {
        vihicalrice = double.parse(amountcontroller.text);
      }
    } catch (a) {
      print("opopo:-- ${a}");
    }

    if (acceptvehrequest["c_id"]
        .toString()
        .contains(useridgloable.toString())) {
      print("condition done");
      driveridloader == false;
      print("condition done1");

      final validContext = Get.context;
      if (validContext == null) return;

      if (isParcel) {
        print('.................. Parcel Flow ....................');
        globalParcelDriverAcceptClass.driverdetailfunction(
            context: validContext,
            lat: latitudepick,
            long: longitudepick,
            d_id: acceptvehrequest["uid"].toString(),
            request_id: acceptvehrequest["request_id"].toString());
      } else {
        print('...............  Taxi Flow.......................');
        final socketRequestId = acceptvehrequest["request_id"].toString();
        // Resolve the correct driver d_id from the loaded ride list
        final rideList = upcomingRequestController
            .allRequestDataModelupcoming.value?.reuqestList;
        final matchedRide = rideList?.firstWhere(
          (r) => r.id.toString() == socketRequestId,
          orElse: () => rideList.first,
        );
        final resolvedDId = (matchedRide?.dId?.isNotEmpty == true)
            ? matchedRide!.dId!
            : acceptvehrequest["uid"].toString();
        print('[socket] Resolved d_id: $resolvedDId for request_id: $socketRequestId');
        globalDriverAcceptClass.driverdetailfunction(
            context: validContext,
            lat: latitudepick,
            long: longitudepick,
            d_id: resolvedDId,
            request_id: socketRequestId);
      }

      print("condition done2");
    } else {
      print("condition not done");
    }
  }

  /// Cancels any status-0 (still-searching) request on app start/resume.
  /// - If a saved start time exists and elapsed >= timeout → cancel (timed out)
  /// - If NO saved start time exists → also cancel (stale from a previous
  ///   session before we introduced the timestamp, or app was force-killed)
  Future<void> _cancelElapsedSearchRequests() async {
    if (!mounted || useridgloable == null) return;
    final upcomingData =
        upcomingRequestController.allRequestDataModelupcoming.value;
    if (upcomingData?.reuqestList == null) return;

    for (final r in upcomingData!.reuqestList!) {
      if (r.status?.toString() != '0') continue;
      final reqId = r.id.toString();
      final elapsed = await getSearchElapsedSeconds(requestId: reqId);

      // Cancel if: (a) elapsed time exceeded limit, or (b) no timestamp saved
      // (stale request from before the timer feature / killed session)
      final shouldCancel = elapsed == null || elapsed >= searchTotalSeconds;

      if (shouldCancel) {
        clearSearchStart();
        try {
          await removeRequest.removeApi(
              uid: useridgloable.toString(), silent: true);
          socket.emit('AcceRemoveOther', {
            'requestid': reqId,
            'driverid': r.dId,
          });
        } catch (_) {}
        // Re-fetch fresh rides after cancelling the stale one
        await upcomingRequestController.upcomingRequestApi(
            uid: useridgloable.toString());
        return;
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (socketInitialized && !keepSocketAlive) {
      try {
        // Remove all event listeners before disconnecting to prevent stale handlers
        socket.off('Ride_Complete_Notify');
        socket.off('Vehicle_Ride_Start_End$useridgloable');
        socket.off('home');
        socket.off('home_error');
        socket.off('Driver_location_On');
        socket.off('Drive_location_Off');
        socket.off('Driver_location_Update');
        socket.off('acceptvehrequest$useridgloable');
        socket.off('accept_parcel_delivery$parcel_useridgloable');
        socket.off('connect');
        socket.off('disconnect');
        socket.off('connect_error');
        socket.disconnect();
        socket.dispose();
      } catch (e) {
        print('[socket] Error disposing socket: $e');
      }
      socketInitialized = false;
    }
    if (!keepSocketAlive) {
      socketHealthTimer?.cancel();
      socketHealthTimer = null;
    }
    keepSocketAlive = false;
    subscription.cancel();
    if (controller != null && !isControllerDisposed) {
      isControllerDisposed = true;
      controller!.dispose();
    }
    sheetController.dispose();
    super.dispose();
  }

  void _showLocationSettingsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Location Permission Required'),
        content: const Text(
          'PoolPal needs your location to set the pickup point. Please enable it from settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Geolocator.openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _checkNotificationPermission() async {
    // Small delay so the home screen loads first
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    // Only prompt once — don't nag on every home screen visit
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('notif_permission_asked') == true) return;

    // Use Firebase's own check — more reliable than permission_handler on iOS
    try {
      final settings =
          await FirebaseMessaging.instance.getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        // Already granted — mark as asked so we don't check again
        await prefs.setBool('notif_permission_asked', true);
        return;
      }
    } catch (_) {
      return;
    }

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Enable Notifications'),
        content: const Text(
          'Turn on notifications to get ride updates, captain alerts, and offers.',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              // Mark as asked so we don't show again
              await prefs.setBool('notif_permission_asked', true);
            },
            child: const Text('Skip'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await FirebaseMessaging.instance.requestPermission(
                alert: true,
                badge: true,
                sound: true,
              );
              await prefs.setBool('notif_permission_asked', true);
              // Do not call openAppSettings() automatically — on iOS the
              // native dialog is shown by requestPermission() itself; forcing
              // Settings open when the user just denied is jarring.
            },
            child: const Text('Enable'),
          ),
        ],
      ),
    );
  }

  void getConnectivity() {
    subscription = Connectivity().onConnectivityChanged.listen(
      (List<ConnectivityResult> results) async {
        bool currentStatus =
            await InternetConnectionChecker.createInstance().hasConnection;

        if (!mounted) return;
        if (!currentStatus && !isAlertSet) {
          showDialogBox();
          if (mounted) setState(() => isAlertSet = true);
        } else if (currentStatus && isAlertSet) {
          if (mounted) Navigator.pop(context);
          if (mounted) setState(() => isAlertSet = false);
        }
      },
    );
  }

  showDialogBox() => showCupertinoDialog<String>(
        context: context,
        builder: (BuildContext context) => CupertinoAlertDialog(
          title: Text('No Connection'.tr),
          content: Text('Please check your internet connectivity'.tr),
          actions: <Widget>[
            TextButton(
              onPressed: () async {
                Navigator.pop(context, 'Cancel');
                setState(() => isAlertSet = false);
                isDeviceConnected =
                    await InternetConnectionChecker.createInstance()
                        .hasConnection;
                if (!isDeviceConnected && isAlertSet == false) {
                  showDialogBox();
                  setState(() => isAlertSet = true);
                }
              },
              child: Text('OK'.tr),
            ),
          ],
        ),
      );

  // Poliline Map Code

  //+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++

  late GoogleMapController mapController11;

  Map<MarkerId, Marker> markers11 = {};
  Map<PolylineId, Polyline> polylines11 = {};
  List<LatLng> polylineCoordinates11 = [];
  PolylinePoints polylinePoints11 = PolylinePoints();

  void _onMapCreated11(GoogleMapController controller) async {
    mapController11 = controller;
  }

  Future<Uint8List> getImages11(String path, int width) async {
    ByteData data = await rootBundle.load(path);
    ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List(),
        targetHeight: width);
    ui.FrameInfo fi = await codec.getNextFrame();
    return (await fi.image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
  }

  // Multiple pin function

  _addMarker11(LatLng position, String id, BitmapDescriptor descriptor) async {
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
                          picktitle == "" ? pickupcontroller.text : picktitle,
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
    markers11[markerId] = marker;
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
                          droptitle,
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
    markers11[markerId] = marker;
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
                            style: GoogleFonts.roboto(
                              color: Colors.black,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            "${droptitlelist[a]["subt"]}",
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

      markers11[markerId] = marker;
    }
  }

  Future getDirections11(
      {required PointLatLng lat1,
      required PointLatLng lat2,
      required List<PointLatLng> dropOffPoints}) async {
    markers.remove(const MarkerId("my_1"));

    List<LatLng> polylineCoordinates = [];
    List<PointLatLng> allPoints = [lat1, lat2, ...dropOffPoints];

    for (int i = 0; i < allPoints.length - 1; i++) {
      PointLatLng point1 = allPoints[i];
      PointLatLng point2 = allPoints[i + 1];

      PolylineResult result = await polylinePoints11.getRouteBetweenCoordinates(request: PolylineRequest(origin: point1, destination: point2, mode: TravelMode.driving), googleApiKey: Config.mapkey);

      if (result.points.isNotEmpty) {
        for (var point in result.points) {
          polylineCoordinates.add(LatLng(point.latitude, point.longitude));
        }
      } else {
        // Handle the case where no route is found
      }
    }

    addPolyLine11(polylineCoordinates);
  }

  addPolyLine11(List<LatLng> polylineCoordinates) {
    PolylineId id = const PolylineId("poly");
    Polyline polyline = Polyline(
      polylineId: id,
      color: theamcolor,
      points: polylineCoordinates,
      width: 6,
      startCap: Cap.roundCap,
      endCap: Cap.roundCap,
      jointType: JointType.round,
    );
    polylines11[id] = polyline;
    setState(() {});
  }

  void _addMarkers() async {
    Future<BitmapDescriptor> _loadIcon(String url,
        {int targetWidth = 30, int targetHeight = 50}) async {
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
              targetWidth: targetWidth, targetHeight: targetHeight);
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
      _iconPaths.map((path) => _loadIcon(path)),
    );

    setState(() {
      pickupcontroller.text.isEmpty || dropcontroller.text.isEmpty
          ? setState(() {
              polylines11.clear();
            })
          : "";

      for (var i = 0; i < vihicallocations.length; i++) {
        print(":-- ${homeMapController.homeMapApiModel!.list![i].id}");
        print(":-- ${vihicallocations.length}");
        MarkerId markerId =
            MarkerId("${homeMapController.homeMapApiModel!.list![i].id}");
        Marker marker = Marker(
          markerId: markerId,
          icon: _icons[i],
          position: LatLng(
              double.parse(homeMapController.homeMapApiModel!.list![i].latitude
                  .toString()),
              double.parse(homeMapController.homeMapApiModel!.list![i].longitude
                  .toString())),
        );
        markers[markerId] = marker;
        setState(() {});
      }
    });
  }

  void _addMarkers2() async {
    Future<BitmapDescriptor> _loadIcon(String url) async {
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
      _iconPathsbiddingon.map((path) => _loadIcon(path)),
    );

    setState(() {
      markers11.clear();

      _addMarker11(LatLng(latitudepick, longitudepick), "origin",
          BitmapDescriptor.defaultMarker);

      /// destination marker
      _addMarker2(LatLng(latitudedrop, longitudedrop), "destination",
          BitmapDescriptor.defaultMarkerWithHue(90));

      for (int a = 0; a < _dropOffPoints.length; a++) {
        _addMarker3("destination");
      }

      getDirections11(
          lat1: PointLatLng(latitudepick, longitudepick),
          lat2: PointLatLng(latitudedrop, longitudedrop),
          dropOffPoints: _dropOffPoints);

      for (var i = 0; i < vihicallocationsbiddingon.length; i++) {
        final markerId =
            MarkerId('${homeMapController.homeMapApiModel!.list![i].id}');
        final marker = Marker(
          markerId: markerId,
          position: LatLng(
              double.parse(homeMapController.homeMapApiModel!.list![i].latitude
                  .toString()),
              double.parse(homeMapController.homeMapApiModel!.list![i].longitude
                  .toString())),
          icon: _icons[i],
        );
        markers11[markerId] = marker; // Add marker to the map
      }
    });
  }

  Map<MarkerId, Marker> markers = {};

  late GoogleMapController mapController1;
  final Completer<GoogleMapController> _mapControllerCompleter = Completer();

  Future fun() async {
    LocationPermission permission;
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) {
        _showLocationSettingsDialog();
      }
      return;
    }

    // 1. Try cached last-known position first (returns instantly, may be null)
    final lastKnown = await Geolocator.getLastKnownPosition();
    if (lastKnown != null && lathome == null) {
      lathome = lastKnown.latitude;
      longhome = lastKnown.longitude;
      debugPrint(
          'Using cached location: ${lastKnown.latitude}, ${lastKnown.longitude}');
      _onAddMarkerButtonPressed(lastKnown.latitude, lastKnown.longitude);
      // Start socket + homeApi immediately with cached position
      if (mounted) {
        setState(() {});
        socketConnect();
      }
    }

    // 2. Get fresh high-accuracy position (can take several seconds)
    var currentLocation = await locateUser();
    debugPrint('Fresh GPS location: ${currentLocation.latitude}');

    lathome = currentLocation.latitude;
    longhome = currentLocation.longitude;
    lathomecurrent = currentLocation.latitude;
    longhomecurrent = currentLocation.longitude;

    _onAddMarkerButtonPressed(
        currentLocation.latitude, currentLocation.longitude);

    // Ensure socket is connected after GPS resolves (may not have been called
    // if cached position was unavailable above)
    if (mounted) {
      socketConnect();
    }

    // Animate map to real GPS location once both GPS and map controller are ready.
    if (_mapControllerCompleter.isCompleted) {
      // Map controller already available — animate immediately
      try {
        await mapController1.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: LatLng(lathome!, longhome!), zoom: 16),
          ),
        );
      } catch (e) {
        debugPrint("animateCamera failed: $e");
      }
    } else {
      _mapControllerCompleter.future.then((controller) async {
        if (!mounted) return;
        try {
          await controller.animateCamera(
            CameraUpdate.newCameraPosition(
              CameraPosition(target: LatLng(lathome!, longhome!), zoom: 16),
            ),
          );
        } catch (e) {
          debugPrint("animateCamera failed (map not ready): $e");
        }
      });
    }

    // Reverse-geocode runs concurrently — does not block homeApi anymore.
    getCurrentLatAndLong(
      currentLocation.latitude,
      currentLocation.longitude,
    );
    print("${currentLocation.longitude}");
  }

  Future<Position> locateUser() async {
    return Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation);
  }

  Future getCurrentLatAndLong(double latitude, double longitude) async {
    lathome = latitude;
    longhome = longitude;
    lathomecurrent = latitude;
    longhomecurrent = longitude;

    try {
      String? nearbyPlaceName;
      String? sublocality;
      String? locality;

      // Use Google Places Nearby Search for accurate POI name (same as PickupDropPoint)
      final nearbyUrl =
          'https://maps.googleapis.com/maps/api/place/nearbysearch/json?location=$latitude,$longitude&radius=50&key=${Config.mapkey}';
      final nearbyResponse = await http.get(Uri.parse(nearbyUrl));
      if (!mounted) return;

      if (nearbyResponse.statusCode == 200) {
        final nearbyData = jsonDecode(nearbyResponse.body);
        if (nearbyData['status'] == 'OK' &&
            nearbyData['results'] != null &&
            (nearbyData['results'] as List).isNotEmpty) {
          final places = nearbyData['results'] as List;
          for (var place in places) {
            final name = place['name'] as String?;
            final types = place['types'] as List?;
            if (name != null &&
                !name.contains('+') &&
                types != null &&
                !types.contains('route') &&
                !types.contains('locality') &&
                !types.contains('political') &&
                !types.contains('sublocality')) {
              nearbyPlaceName = name;
              break;
            }
          }
        }
      }

      // Get sublocality + locality via Geocoding API
      final geocodeUrl =
          'https://maps.googleapis.com/maps/api/geocode/json?latlng=$latitude,$longitude&key=${Config.mapkey}';
      final geocodeResponse = await http.get(Uri.parse(geocodeUrl));
      if (!mounted) return;

      if (geocodeResponse.statusCode == 200) {
        final data = jsonDecode(geocodeResponse.body);
        if (data['status'] == 'OK' &&
            data['results'] != null &&
            (data['results'] as List).isNotEmpty) {
          final addressComponents =
              data['results'][0]['address_components'] as List?;
          if (addressComponents != null) {
            for (var component in addressComponents) {
              final types = component['types'] as List;
              if (types.contains('sublocality_level_1') ||
                  types.contains('sublocality')) {
                sublocality = component['long_name'];
              } else if (types.contains('locality')) {
                locality = component['long_name'];
              }
            }
          }
        }
      }

      // Set picktitle/picksubtitle for current location
      picktitle =
          nearbyPlaceName ?? sublocality ?? locality ?? '$latitude, $longitude';
      final subtitleParts = <String>[
        if (sublocality != null && sublocality != picktitle) sublocality,
        if (locality != null && locality != picktitle) locality,
      ];
      picksubtitle = subtitleParts.join(', ');

      List<String> addressParts = [];
      if (nearbyPlaceName != null) addressParts.add(nearbyPlaceName);
      if (sublocality != null) addressParts.add(sublocality);
      if (locality != null) addressParts.add(locality);

      if (addressParts.isNotEmpty) {
        addresshome = addressParts.join(', ');
      } else {
        addresshome = '$latitude, $longitude';
      }

      // Remove any Plus Codes if present
      addresshome =
          addresshome.replaceAll(RegExp(r'[A-Z0-9]{4}\+[A-Z0-9]+,?\s*'), '');
    } catch (e) {
      print("Google API failed, falling back to placemarkFromCoordinates: $e");
      // Fallback to basic geocoding
      try {
        final placemarks = await placemarkFromCoordinates(latitude, longitude);
        if (placemarks.isNotEmpty) {
          String name = placemarks.first.name ?? '';
          if (name.contains('+')) {
            name =
                placemarks.first.street ?? placemarks.first.subLocality ?? '';
          }
          picktitle = name.isNotEmpty
              ? name
              : (placemarks.first.subLocality ??
                  placemarks.first.locality ??
                  '$latitude, $longitude');
          final fallbackParts = <String>[
            if (placemarks.first.subLocality != null &&
                placemarks.first.subLocality != picktitle)
              placemarks.first.subLocality!,
            if (placemarks.first.locality != null &&
                placemarks.first.locality != picktitle)
              placemarks.first.locality!,
          ];
          picksubtitle = fallbackParts.join(', ');
          addresshome =
              '$name, ${placemarks.first.subLocality ?? placemarks.first.locality}, ${placemarks.first.locality}';
        } else {
          addresshome = '$latitude, $longitude';
        }
      } catch (fallbackError) {
        print("placemarkFromCoordinates also failed: $fallbackError");
        addresshome = '$latitude, $longitude';
      }
    }

    if (!mounted) return;

    if (pickupcontroller.text.isEmpty) {
      pickupcontroller.text = addresshome.toString();
    }

    print("FIRST USER CURRENT LOCATION :-- $addresshome");
    print("FIRST USER CURRENT LOCATION :-- $lathome");
    print("FIRST USER CURRENT LOCATION :-- $longhome");

    setState(() {});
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

  Future<void> _onAddMarkerButtonPressed(double? lat, long) async {
    if (!mounted) return;
    final Uint8List markIcon = await getImages("assets/location_home.png", 180);
    if (!mounted) return;
    Marker marker = Marker(
      markerId: const MarkerId("my_1"),
      icon: BitmapDescriptor.fromBytes(markIcon),
      position:
          LatLng(double.parse(lat.toString()), double.parse(long.toString())),
      onTap: () {
        showDialog(
          barrierColor: Colors.transparent,
          context: context,
          builder: (context) {
            return StatefulBuilder(
              builder: (context, setState) {
                return Dialog(
                  alignment: const Alignment(0, -0.22),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 0,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      color: Colors.white,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "$addresshome",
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
    markers[const MarkerId("my_1")] = marker;

    if (mounted) setState(() {});
  }

  Future _navigateAndRefresh() async {
    // Safely determine bidding value with null checks
    String biddingValue = "0";
    if (homeApiController.homeapimodel != null &&
        homeApiController.homeapimodel!.categoryList != null &&
        homeApiController.homeapimodel!.categoryList!.isNotEmpty &&
        select1 < homeApiController.homeapimodel!.categoryList!.length) {
      biddingValue = homeApiController
              .homeapimodel!.categoryList![select1].bidding
              ?.toString() ??
          "0";
    }

    final result = await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => PickupDropPoint(
                  pagestate: false,
                  bidding: biddingValue,
                )));
    if (result != null && result.shouldRefresh) {}
    return result;
  }

  void _refreshPage() {
    setState(() {});
  }

  socateempt() {
    print("SOCATE SCOCATDFJH");
    socket.emit('vehiclerequest', {
      'requestid': request_id,
      'driverid': calculateController.calCulateModel!.driverId,
      'c_id': useridgloable
    });

    print("[socket] datadatatdatadtad:- ${socket}");
  }

  socateemptParcel() {
    print("[socket] SOCATE SCOCATDFJH");

    socket.emit('parcel_delivery_request', {
      'requestid': request_id,
      'driverid': calculateController.calCulateModel!.driverId,
      'c_id': useridgloable
    });
    print("[socket] datadatatdatadtad:- ${socket}");
  }

  socatloadbidinfdata() {
    socket.emit('load_bidding_data', {
      'uid': useridgloable,
      'request_id': request_id,
      'd_id': calculateController.calCulateModel!.driverId
    });
  }

  void refreshAnimation() {
    controller!.reset();
    controller!.repeat(reverse: false);
  }

  bool offerpluse = false;

  bool cancelloader = false;

  List drowertitle = [
    "Home".tr,
    "My Ride".tr,
    "Wallet".tr,
    "Profile".tr,
    "Language".tr,
    "Refer and earn".tr,
    "Faq".tr,
    "Notifications".tr,
    "Dark Mode".tr,
  ];

  List drowerimage = [
    "assets/svgpicture/myride.svg",
    "assets/images/myride.png",
    "assets/images/wallet.png",
    "assets/images/profile.png",
    "assets/images/language.png",
    "assets/images/refer.png",
    "assets/images/faq.png",
    "assets/images/notification.png",
    "assets/images/darkmode.png",
  ];
  List drowerimage1 = [
    "assets/images/privacy_policy.png",
    "assets/images/terms.png",
    "assets/images/contact_us.png",
    "assets/images/cancellation_policy.png",
  ];

  ColorNotifier notifier = ColorNotifier();
  int _lastNavIndex = -1;

  void _refreshUpcomingIfNeeded(int navIndex) {
    // Only refresh when switching TO home tab (index 0) from another tab
    if (navIndex == 0 && _lastNavIndex != 0 && _lastNavIndex != -1) {
      // Schedule after the current build frame to avoid setState-during-build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || useridgloable == null) return;
        final uid = useridgloable.toString();

        // Refresh upcoming rides
        upcomingRequestController.upcomingRequestApi(uid: uid);
        upcomingRequestController.upcomingParcelRequestApi(uid: uid);

        // Refresh home data (category list, running rides, etc.)
        homeApiController
            .homeApi(
                uid: uid, lat: lathome.toString(), lon: longhome.toString())
            .then((value) {
          if (homeApiController.homeapimodel?.categoryList?.isNotEmpty ==
              true) {
            mid =
                homeApiController.homeapimodel!.categoryList![0].id.toString();
            mroal = homeApiController.homeapimodel!.categoryList![0].role
                .toString();
          }
          if (mounted) setState(() {});
        });

        // Refresh wallet balance
        homeWalletApiController.homwwalleteApi(uid: uid, context: context);

        // Refresh payment methods
        paymentGetApiController.paymentlistApi(context).then((_) {
          final paymentList =
              paymentGetApiController.paymentgetwayapi?.paymentList;
          if (paymentList == null || paymentList.isEmpty) return;
          final defaultId = int.tryParse(paymentGetApiController
                  .paymentgetwayapi?.defaultPayment
                  .toString() ??
              '');
          for (int i = 1; i < paymentList.length; i++) {
            if (defaultId != null && defaultId == paymentList[i].id) {
              if (mounted) {
                setState(() {
                  payment = paymentList[i].id!;
                  paymentname = paymentList[i].name!;
                });
              }
              break;
            }
          }
        });
      });
    }
    _lastNavIndex = navIndex;
  }

  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    final navIndex = context.watch<BottomNavProvider>().currentIndex;
    _refreshUpcomingIfNeeded(navIndex);
    userId = userid.toString();
    return Scaffold(
      body: GetBuilder<HomeApiController>(
        builder: (homeApiController) {
          return homeApiController.isLoading
              ? const MapSkeletonLoader()
              : Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(
                          bottom: MediaQuery.of(context).size.height * .55),
                      child: GoogleMap(
                        gestureRecognizers: {
                          Factory<PanGestureRecognizer>(
                              () => PanGestureRecognizer()),
                          Factory<ScaleGestureRecognizer>(
                              () => ScaleGestureRecognizer()),
                        },
                        initialCameraPosition: pickupcontroller.text.isEmpty ||
                                dropcontroller.text.isEmpty
                            ? CameraPosition(
                                target: LatLng(
                                    lathome ?? 17.3850, longhome ?? 78.4867),
                                zoom: 13)
                            : CameraPosition(
                                target: LatLng(latitudepick, longitudepick),
                                zoom: 13),
                        mapType: MapType.normal,
                        markers: Set<Marker>.of(markers.values),
                        onTap: (argument) {
                          print('tapping');
                          try {
                            mapController1
                                .animateCamera(
                              CameraUpdate.newCameraPosition(
                                CameraPosition(
                                  target: LatLng(
                                      argument.latitude, argument.longitude),
                                  zoom: 16,
                                ),
                              ),
                            )
                                .catchError((e) {
                              debugPrint("animateCamera failed: $e");
                            });
                          } catch (e) {
                            debugPrint("animateCamera failed: $e");
                          }
                          return;
                          setState(() {
                            _onAddMarkerButtonPressed(
                                argument.latitude, argument.longitude);
                            lathome = argument.latitude;
                            longhome = argument.longitude;
                            getCurrentLatAndLong(
                              lathome,
                              longhome,
                            );
                            homeMapController
                                .homemapApi(
                                    mid: mid,
                                    lat: lathome.toString(),
                                    lon: longhome.toString())
                                .then((value) {
                              setState(() {});
                              print("///:---  ${value["Result"]}");

                              if (value["Result"] == false) {
                                setState(() {
                                  vihicallocations.clear();
                                  markers.clear();
                                  _addMarkers();
                                  print(
                                      "***if condition+++:---  $vihicallocations");
                                });
                              } else {
                                setState(() {});
                                vihicallocations.clear();
                                for (int i = 0;
                                    i <
                                        homeMapController
                                            .homeMapApiModel!.list!.length;
                                    i++) {
                                  vihicallocations.add(LatLng(
                                      double.parse(homeMapController
                                          .homeMapApiModel!.list![i].latitude
                                          .toString()),
                                      double.parse(homeMapController
                                          .homeMapApiModel!.list![i].longitude
                                          .toString())));
                                  _iconPaths.add(Config.fullImageUrl(
                                      homeMapController
                                          .homeMapApiModel!.list![i].image));
                                }
                                _addMarkers();
                              }

                              print("******-**:::::------$vihicallocations");
                            });
                          });
                        },
                        myLocationEnabled: true,
                        myLocationButtonEnabled: false,
                        zoomGesturesEnabled: true,
                        tiltGesturesEnabled: true,
                        zoomControlsEnabled: false,
                        onMapCreated: (controller) {
                          controller.setMapStyle(themeForMap);
                          mapController1 = controller;
                          if (mounted) setState(() {});
                          // Complete the controller so fun() can animate once GPS resolves.
                          if (!_mapControllerCompleter.isCompleted) {
                            _mapControllerCompleter.complete(controller);
                          }
                          // If pickup/drop are already set (e.g. from API data),
                          // re-draw markers now that the map controller is ready
                          if (pickupcontroller.text.isNotEmpty &&
                              dropcontroller.text.isNotEmpty) {
                            _addMarkers2();
                          }
                          // If GPS already resolved before map was created, animate now.
                          if (lathome != null && longhome != null) {
                            try {
                              controller
                                  .animateCamera(
                                CameraUpdate.newCameraPosition(
                                  CameraPosition(
                                    target: LatLng(lathome!, longhome!),
                                    zoom: 16,
                                  ),
                                ),
                              )
                                  .catchError((e) {
                                debugPrint("animateCamera failed: $e");
                              });
                            } catch (e) {
                              debugPrint("animateCamera failed: $e");
                            }
                          }
                        },
                        polylines: const {},
                      ),
                    ),
                    Positioned(
                        bottom: 10 + MediaQuery.of(context).size.height * .65,
                        right: 16,
                        child: InkWell(
                          onTap: () {
                            try {
                              mapController1
                                  .animateCamera(
                                CameraUpdate.newCameraPosition(
                                  CameraPosition(
                                    target: LatLng(
                                        double.parse(lathome.toString()),
                                        double.parse(longhome.toString())),
                                    zoom: 16,
                                  ),
                                ),
                              )
                                  .catchError((e) {
                                debugPrint("animateCamera failed: $e");
                              });
                            } catch (e) {
                              debugPrint("animateCamera failed: $e");
                            }
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: const Icon(Icons.my_location,
                                  color: Color(0xff3683EF)),
                            ),
                          ),
                        )),
                    DraggableScrollableSheet(
                      controller: sheetController,
                      initialChildSize: 0.65,
                      minChildSize: 0.65,
                      maxChildSize: 0.65,
                      builder: (context, scrollController) {
                        return Material(
                          color: notifier.containercolore,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(25),
                            topRight: Radius.circular(25),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: ListView(
                              controller: scrollController,
                              padding: EdgeInsets.zero,
                              children: [
                                Center(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade200,
                                      borderRadius: const BorderRadius.all(
                                          Radius.circular(10)),
                                    ),
                                    height: 4,
                                    width: 40,
                                  ),
                                ),
                                SizedBox(
                                  height: 20,
                                ),
                                Text(
                                  'Our Services',
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 22,
                                    color: notifier.textColor,
                                    fontWeight: FontWeight.w800,
                                    height: 1.02,
                                    letterSpacing: -0.55,
                                  ),
                                ),
                                SizedBox(height: 12),
                                _buildServicePanel(
                                  onTap: (service) async {
                                    HapticFeedback.lightImpact();
                                    final result = await _navigateAndRefresh();
                                    if (result == null) {
                                      return;
                                    }
                                    return;
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => HomeScreen(
                                          latpic: latitudepick,
                                          longpic: longitudepick,
                                          latdrop: latitudedrop,
                                          longdrop: longitudedrop,
                                          destinationlat: destinationlat,
                                        ),
                                      ),
                                    );
                                    if (service['key'] == "Taxi Booking") {
                                      print("Taxi booking clicked");
                                      print(
                                          'Destination Points Length: ${destinationlat.length}');

                                      modual_calculateController
                                          .modualcalculateApi(
                                        context: context,
                                        uid: userid.toString(),
                                        mid: mid,
                                        mrole: mroal,
                                        pickup_lat_lon:
                                            "$latitudepick,$longitudepick",
                                        drop_lat_lon:
                                            "$latitudedrop,$longitudedrop",
                                        drop_lat_lon_list: onlypass,
                                      )
                                          .then((value) {
                                        midseconde = modual_calculateController
                                            .modualCalculateApiModel!
                                            .caldriver![0]
                                            .id!;
                                        vihicalrice = double.parse(
                                            modual_calculateController
                                                .modualCalculateApiModel!
                                                .caldriver![0]
                                                .dropPrice!
                                                .toString());
                                        totalkm = double.parse(
                                            modual_calculateController
                                                .modualCalculateApiModel!
                                                .caldriver![0]
                                                .dropKm!
                                                .toString());
                                        tot_time = modual_calculateController
                                            .modualCalculateApiModel!
                                            .caldriver![0]
                                            .dropTime!
                                            .toString();
                                        tot_hour = modual_calculateController
                                            .modualCalculateApiModel!
                                            .caldriver![0]
                                            .dropHour!
                                            .toString();
                                        vihicalname = modual_calculateController
                                            .modualCalculateApiModel!
                                            .caldriver![0]
                                            .name!
                                            .toString();
                                        vihicalimage =
                                            modual_calculateController
                                                .modualCalculateApiModel!
                                                .caldriver![0]
                                                .image!
                                                .toString();
                                        vehicle_id = modual_calculateController
                                            .modualCalculateApiModel!
                                            .caldriver![0]
                                            .id!
                                            .toString();

                                        print(
                                            "✅ Taxi Data Loaded: $vihicalname");
                                      });
                                    } else if (service['key'] ==
                                        "Goods & Transport") {
                                      print("Goods Transportation clicked");
                                      print(
                                          'Destination Points Length: ${_dropOffPoints.length}');
                                      print(
                                          'Destination Points Length: ${destinationlat.length}');

                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              ParcelHomeScreen(
                                            latpic: latitudepick,
                                            longpic: longitudepick,
                                            latdrop: latitudedrop,
                                            longdrop: longitudedrop,
                                            destinationlat: destinationlat,
                                          ),
                                        ),
                                      );

                                      parcelModualCalculateController
                                          .modualcalculateApi(
                                        context: context,
                                        uid: userid.toString(),
                                        mid: '2',
                                        weight: weight,
                                        pickup_lat_lon:
                                            "$latitudepick,$longitudepick",
                                        drop_lat_lon:
                                            "$latitudedrop,$longitudedrop",
                                        drop_lat_lon_list: onlypass,
                                      )
                                          .then((value) {
                                        final model =
                                            parcelModualCalculateController
                                                .parcelModualCalculateApiModel;
                                        if (model == null) {
                                          print(
                                              "🚨 Error: API returned null model");
                                          return;
                                        }

                                        parcelMidseconde =
                                            model.calDriver![0].id!;
                                        parcelPrice = double.parse(model
                                            .calDriver![0].dropPrice!
                                            .toString());
                                        parcelTotalkm = double.parse(model
                                            .calDriver![0].dropKm!
                                            .toString());
                                        parcelTot_time = model
                                            .calDriver![0].dropTime!
                                            .toString();
                                        parcelTot_hour = model
                                            .calDriver![0].dropHour!
                                            .toString();
                                        parcelVehicalname = model
                                            .calDriver![0].name!
                                            .toString();
                                        parcelVehicalimage = model
                                            .calDriver![0].image!
                                            .toString();
                                        parcelVehicle_id =
                                            model.calDriver![0].id!.toString();

                                        print(
                                            "✅ Parcel Loaded: $parcelVehicalname");
                                      }).catchError((error) {
                                        print("❌ API Error: $error");
                                      });
                                    } else if (service['key'] ==
                                            "Car \nPooling" ||
                                        service['key'] == "Poolpal \nYatra") {
                                      showToastForDuration("Working on it", 1);
                                      print("${service['title']} clicked");
                                    } else {
                                      showToastForDuration("Working on it", 1);
                                    }
                                  },
                                ),
                                const SizedBox(height: 10),
                              ],
                            ),
                          ),
                        );
                      },
                    )
                  ],
                );
        },
      ),
    );
  }

  Widget taxiBookingWidget(HomeApiController homeApiController) {
    return StatefulBuilder(builder: (context, setState) {
      return SingleChildScrollView(
        // Use SingleChildScrollView to allow content to scroll if it overflows
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          child: Column(
            mainAxisSize:
                MainAxisSize.min, // Sheet takes minimum vertical space
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16.0),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              SizedBox(
                height: 8.h,
              ),
              ListView.builder(
                physics: NeverScrollableScrollPhysics(),
                clipBehavior: Clip.none,
                itemCount: homeApiController.homeapimodel!.categoryList!.length,
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  return InkWell(
                    onTap: () {
                      setState(() {
                        select1 = index;
                        mid = homeApiController
                            .homeapimodel!.categoryList![index].id
                            .toString();
                        mroal = homeApiController
                            .homeapimodel!.categoryList![index].role
                            .toString();
                        print("*****mid*-**:::::------$mid");
                        _iconPaths.clear();
                        vihicallocations.clear();
                        _iconPathsbiddingon.clear();
                        vihicallocationsbiddingon.clear();

                        pickupcontroller.text.isEmpty ||
                                dropcontroller.text.isEmpty
                            ? markers.clear()
                            : "";
                        pickupcontroller.text.isEmpty ||
                                dropcontroller.text.isEmpty
                            ? fun().then((value) {
                                setState(() {});
                                getCurrentLatAndLong(lathome, longhome);
                              })
                            : "";

                        pickupcontroller.text.isEmpty ||
                                dropcontroller.text.isEmpty
                            ? homeMapController
                                .homemapApi(
                                    mid: mid,
                                    lat: lathome.toString(),
                                    lon: longhome.toString())
                                .then(
                                (value) {
                                  setState(() {});
                                  print("///:---  ${value["Result"]}");

                                  if (value["Result"] == false) {
                                    setState(() {
                                      vihicallocations.clear();
                                      markers.clear();
                                      _addMarkers();
                                      fun().then((value) {
                                        setState(() {});
                                        getCurrentLatAndLong(lathome, longhome);
                                      });
                                      print(
                                          "***if condition+++:---  $vihicallocations");
                                    });
                                  } else {
                                    setState(() {});
                                    for (int i = 0;
                                        i <
                                            homeMapController
                                                .homeMapApiModel!.list!.length;
                                        i++) {
                                      vihicallocations.add(LatLng(
                                          double.parse(homeMapController
                                              .homeMapApiModel!
                                              .list![i]
                                              .latitude
                                              .toString()),
                                          double.parse(homeMapController
                                              .homeMapApiModel!
                                              .list![i]
                                              .longitude
                                              .toString())));
                                      _iconPaths.add(Config.fullImageUrl(
                                          homeMapController.homeMapApiModel!
                                              .list![i].image));
                                    }
                                    _addMarkers();
                                  }

                                  print(
                                      "******-**:::::------$vihicallocations");
                                },
                              )
                            : homeMapController
                                .homemapApi(
                                    mid: mid,
                                    lat: lathome.toString(),
                                    lon: longhome.toString())
                                .then(
                                (value) {
                                  setState(() {});
                                  print("///:---  ${value["Result"]}");

                                  if (value["Result"] == false) {
                                    setState(() {
                                      vihicallocationsbiddingon.clear();
                                      markers.clear();
                                      _addMarkers2();
                                      print(
                                          "***if condition+++:---  $vihicallocationsbiddingon");
                                    });
                                  } else {
                                    setState(() {});
                                    for (int i = 0;
                                        i <
                                            homeMapController
                                                .homeMapApiModel!.list!.length;
                                        i++) {
                                      vihicallocationsbiddingon.add(LatLng(
                                          double.parse(homeMapController
                                              .homeMapApiModel!
                                              .list![i]
                                              .latitude
                                              .toString()),
                                          double.parse(homeMapController
                                              .homeMapApiModel!
                                              .list![i]
                                              .longitude
                                              .toString())));
                                      _iconPathsbiddingon.add(
                                          Config.fullImageUrl(homeMapController
                                              .homeMapApiModel!
                                              .list![i]
                                              .image));
                                    }
                                    _addMarkers2();
                                  }

                                  print(
                                      "******-**:::::------$vihicallocationsbiddingon");
                                },
                              );

                        calculateController
                            .calculateApi(
                                context: context,
                                uid: userid.toString(),
                                mid: mid,
                                mrole: mroal,
                                pickup_lat_lon: "$latitudepick,$longitudepick",
                                drop_lat_lon: "$latitudedrop,$longitudedrop",
                                drop_lat_lon_list: onlypass)
                            .then(
                          (value) {
                            dropprice = 0;
                            minimumfare = 0;
                            maximumfare = 0;

                            if (value["Result"] == true) {
                              amountresponse = "true";
                              dropprice = value["drop_price"];
                              minimumfare =
                                  value["vehicle"]["minimum_fare"] ?? 0;
                              maximumfare =
                                  value["vehicle"]["maximum_fare"] ?? 0;
                              responsemessage = value["message"];

                              tot_hour = value["tot_hour"].toString();
                              tot_time = value["tot_minute"].toString();
                              vehicle_id = value["vehicle"]["id"].toString();
                              vihicalrice =
                                  double.parse(value["drop_price"].toString());
                              totalkm =
                                  double.parse(value["tot_km"].toString());
                              tot_secound = "0";

                              vihicalimage =
                                  value["vehicle"]["map_img"].toString();
                              vihicalname = value["vehicle"]["name"].toString();

                              setState(() {});
                            } else {
                              amountresponse = "false";
                              responsemessage =
                                  value["message"]?.toString() ?? "";
                              print(
                                  "jojojojojojojojojojojojojojojojojojojojojojojojo");
                              setState(() {});
                            }

                            print(
                                "********** dropprice **********:----- $dropprice");
                            print(
                                "********** minimumfare **********:----- $minimumfare");
                            print(
                                "********** maximumfare **********:----- $maximumfare");
                          },
                        );
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                          vertical: 4.0, horizontal: 4.0),
                      padding: select1 == index
                          ? const EdgeInsets.all(12)
                          : const EdgeInsets.only(
                              bottom: 16.0, left: 16, right: 16),
                      decoration: BoxDecoration(
                        color: select1 == index
                            ? theamcolor.withAlpha(50)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10.0),
                        border: select1 == index
                            ? Border.all(color: theamcolor, width: 1.5)
                            : null,
                      ),
                      child: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Arrival in 2mins'.tr,
                                style: GoogleFonts.inter(
                                  fontSize: 12.sp,
                                  color: Colors.green[700],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    height: 40,
                                    width: 40,
                                    child: Image.network(
                                      Config.fullImageUrl(homeApiController
                                              .homeapimodel
                                              ?.categoryList?[index]
                                              .image ??
                                          ''),
                                      height: 40,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        return const Icon(
                                          Icons.error_outline,
                                          color: Colors.grey,
                                          size: 40,
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "${homeApiController.homeapimodel!.categoryList![index].name}",
                                        style: GoogleFonts.inter(
                                          fontSize: 16.sp,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.black,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Text(
                                            'Drop at 10'.tr,
                                            style: GoogleFonts.inter(
                                              fontSize: 14.0,
                                              fontWeight: select1 == index
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                            ),
                                          ),
                                          const SizedBox(
                                            width: 6,
                                          ),
                                          if (select1 == index)
                                            const Icon(Icons.person),
                                          if (select1 == index)
                                            const SizedBox(
                                              width: 2,
                                            ),
                                          if (select1 == index)
                                            Text(
                                              "4",
                                              style: GoogleFonts.inter(
                                                fontSize: 14.0,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const Spacer(),
                          if (select1 == index)
                            Text(
                              '${currencyy ?? globalcurrency} ${dropprice ?? ""}',
                              style: GoogleFonts.inter(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              homeApiController.homeapimodel!.categoryList![select1].bidding ==
                      "1"
                  ? Padding(
                      padding: const EdgeInsets.only(left: 20, right: 20),
                      child: InkWell(
                        onTap: () {
                          Buttonpresebottomshhet();
                        },
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.grey.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(left: 10, right: 10),
                            child: Row(
                              children: [
                                (pickupcontroller.text.isEmpty ||
                                        dropcontroller.text.isEmpty)
                                    ? Text(
                                        "${currencyy ?? globalcurrency}",
                                        style: GoogleFonts.roboto(
                                            color: notifier.textColor,
                                            fontSize: 16),
                                      )
                                    : Text(
                                        "${currencyy ?? globalcurrency} ${dropprice == null ? "" : dropprice}",
                                        style: GoogleFonts.roboto(
                                            color: notifier.textColor,
                                            fontSize: 16),
                                      ),
                                const SizedBox(
                                  width: 8,
                                ),
                                Text(
                                  "Offer your fare".tr,
                                  style: GoogleFonts.roboto(
                                      color: notifier.textColor, fontSize: 16),
                                ),
                                const Spacer(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox(),
              pickupcontroller.text.isEmpty || dropcontroller.text.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(10),
                      child: CommonButton(
                          containcolore: theamcolor.withOpacity(0.2),
                          onPressed1: () {
                            showAppToast(
                                "Select a pickup location before continuing.");
                          },
                          context: context,
                          txt1: "Find a driver".tr),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(10),
                      child: CommonButton(
                          containcolore: theamcolor,
                          onPressed1: homeApiController.homeapimodel!
                                      .categoryList![select1].bidding ==
                                  "1"
                              ? () {
                                  if (isLoad) {
                                    return;
                                  } else {
                                    isLoad = true;
                                  }
                                  homeApiController
                                      .homeApi(
                                          uid: userid.toString(),
                                          lat: lathome.toString(),
                                          lon: longhome.toString())
                                      .then(
                                    (value) {
                                      if (value["Result"] == true) {
                                        setState(() {
                                          Buttonpresebottomshhet();
                                          isLoad = false;
                                        });
                                      } else {}
                                    },
                                  );
                                }
                              : () {
                                  print("222222222222");
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) => HomeScreen(
                                            latpic: latitudepick,
                                            longpic: longitudepick,
                                            latdrop: latitudedrop,
                                            longdrop: longitudedrop,
                                            destinationlat: destinationlat)),
                                  );
                                },
                          context: context,
                          txt1: "Find a driver".tr),
                    )
            ],
          ),
        ),
      );
    });
  }

  Future<void> openWebLink(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication, // opens in browser
      );
    } else {
      throw 'Could not launch $url';
    }
  }

  final FocusNode _focusNode = FocusNode();

  int? couponindex;

  Buttonpresebottomshhet() {
    if (pickupcontroller.text.isEmpty || dropcontroller.text.isEmpty) {
      showAppToast("Select Pickup and Drop");
    } else if (amountresponse == "false") {
      showAppToast(responsemessage.trim().isNotEmpty
          ? responsemessage
          : "Service not available in your selected location!");
    } else if (dropprice == 0) {
      showAppToast(responsemessage);
    } else if (calculateController.calCulateModel?.driverId?.isEmpty ?? true) {
      showAppToast(responsemessage.trim().isNotEmpty
          ? responsemessage
          : "No drivers available nearby. Please try again.");
    } else {
      toast = 0;
      amountcontroller.text = dropprice.toString();

      print('.....................');
      print(maximumfare);
      print('.....................');
      // Safely parse maximumfare and minimumfare, defaulting to 0 if null or invalid
      int maxprice = 0;
      int minprice = 0;
      try {
        if (maximumfare != null && maximumfare.toString().trim().isNotEmpty) {
          maxprice = int.parse(maximumfare.toString());
        }
      } catch (e) {
        print("Error parsing maximumfare: $e");
        maxprice = 0;
      }
      try {
        if (minimumfare != null && minimumfare.toString().trim().isNotEmpty) {
          minprice = int.parse(minimumfare.toString());
        }
      } catch (e) {
        print("Error parsing minimumfare: $e");
        minprice = 0;
      }
      print("**maxprice**:-- $maxprice");
      print("**minprice**:-- $minprice");

      Get.bottomSheet(
        enableDrag: false,
        isDismissible: false,
        isScrollControlled: true,
        StatefulBuilder(
          builder: (context, setState) {
            return Container(
              width: Get.width,
              decoration: BoxDecoration(
                color: notifier.containercolore,
                borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(15),
                    topRight: Radius.circular(15)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 15, right: 15),
                    child: Column(
                      children: [
                        isanimation == false
                            ? const SizedBox()
                            : lottie.Lottie.asset(
                                "assets/lottie/loadding.json",
                                height: 30,
                              ),
                        const SizedBox(
                          height: 20,
                        ),
                        Row(
                          children: [
                            Spacer(),
                            SizedBox(
                              width: 40,
                            ),
                            Text(
                              "Set your price".tr,
                              style: GoogleFonts.roboto(
                                  color: notifier.textColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 22),
                            ),
                            Spacer(),
                            InkWell(
                              onTap: () {
                                setState(() {
                                  if (controller != null &&
                                      controller!.isAnimating) {
                                    showAppToast(
                                        "Your current request is in progress. You can either wait for it to complete or cancel to perform this action.");
                                  } else {
                                    Get.back();
                                  }
                                });
                              },
                              child: Container(
                                height: 40,
                                width: 40,
                                decoration: BoxDecoration(
                                    color: Colors.grey.withOpacity(0.1),
                                    shape: BoxShape.circle),
                                child: Center(
                                  child: Image(
                                    image: AssetImage("assets/close.png"),
                                    color: notifier.textColor,
                                    height: 20,
                                  ),
                                ),
                              ),
                            )
                          ],
                        ),
                        const SizedBox(
                          height: 10,
                        ),
                        Text("💡Raise the fare, increase your chances.".tr,
                            style: GoogleFonts.roboto(color: Colors.grey)),
                        SizedBox(
                          height: 24,
                        ),
                        SizedBox(
                          height: 40,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              _buildPriceChip(-20, onTap: () {
                                setState(() {
                                  if (controller != null &&
                                      controller!.isAnimating) {
                                    showAppToast(
                                        "Your current request is in progress. You can either wait for it to complete or cancel to perform this action.");
                                  } else {
                                    if (double.parse(dropprice.toString()) >
                                        minprice) {
                                      dropprice -= 20;
                                      amountcontroller.text =
                                          dropprice.toString();
                                      mainamount = dropprice.toString();
                                      offerpluse = true;

                                      if (couponindex != null) {
                                        if (couponadd[couponindex!] == true) {
                                          couponadd[couponindex!] = false;
                                        }
                                      }

                                      couponname = "";
                                      couponId = "";
                                    }
                                  }
                                });
                              }, selectedPrice: 20),
                              _buildPriceChip(-10, onTap: () {
                                setState(() {
                                  if (controller != null &&
                                      controller!.isAnimating) {
                                    showAppToast(
                                        "Your current request is in progress. You can either wait for it to complete or cancel to perform this action.");
                                  } else {
                                    if (double.parse(dropprice.toString()) >
                                        minprice) {
                                      dropprice -= 10;
                                      amountcontroller.text =
                                          dropprice.toString();
                                      mainamount = dropprice.toString();
                                      offerpluse = true;

                                      if (couponindex != null) {
                                        if (couponadd[couponindex!] == true) {
                                          couponadd[couponindex!] = false;
                                        }
                                      }

                                      couponname = "";
                                      couponId = "";
                                    }
                                  }
                                });
                              }, selectedPrice: 10),
                              _buildPriceChip(
                                  int.tryParse(amountcontroller.value.text) ??
                                      0,
                                  isDefault: true, onTap: () {
                                controller != null && controller!.isAnimating
                                    ? showAppToast(
                                        "Your current request is in progress. You can either wait for it to complete or cancel to perform this action.")
                                    : "";
                              }, selectedPrice: 50),
                              _buildPriceChip(10, onTap: () {
                                setState(() {
                                  if (controller != null &&
                                      controller!.isAnimating) {
                                    showAppToast(
                                        "Your current request is in progress. You can either wait for it to complete or cancel to perform this action.");
                                  } else {
                                    if (double.parse(dropprice.toString()) <
                                        maxprice) {
                                      dropprice += 10;
                                      amountcontroller.text =
                                          dropprice.toString();
                                      mainamount = dropprice.toString();
                                      offerpluse = true;
                                      if (couponindex != null) {
                                        if (couponadd[couponindex!] == true) {
                                          couponadd[couponindex!] = false;
                                        }
                                      }

                                      couponname = "";
                                      couponId = "";
                                    }
                                  }

                                  print("////:--- $dropprice");
                                });
                              }, selectedPrice: 10),
                              _buildPriceChip(20, onTap: () {
                                setState(() {
                                  if (controller != null &&
                                      controller!.isAnimating) {
                                    showAppToast(
                                        "Your current request is in progress. You can either wait for it to complete or cancel to perform this action.");
                                  } else {
                                    if (double.parse(dropprice.toString()) <
                                        maxprice) {
                                      dropprice += 20;
                                      amountcontroller.text =
                                          dropprice.toString();
                                      mainamount = dropprice.toString();
                                      offerpluse = true;
                                      if (couponindex != null) {
                                        if (couponadd[couponindex!] == true) {
                                          couponadd[couponindex!] = false;
                                        }
                                      }

                                      couponname = "";
                                      couponId = "";
                                    }
                                  }

                                  print("////:--- $dropprice");
                                });
                              }, selectedPrice: 20),
                            ],
                          ),
                        ),
                        const SizedBox(
                          height: 20,
                        ),
                        toast == 1
                            ? Text(
                                "Maximum fare is $currencyy$maxprice",
                                style: GoogleFonts.roboto(color: Colors.red),
                              )
                            : toast == 2
                                ? Text(
                                    "Minimum fare is $currencyy$minprice",
                                    style:
                                        GoogleFonts.roboto(color: Colors.red),
                                  )
                                : const SizedBox(),
                        const SizedBox(
                          height: 10,
                        ),
                        const SizedBox(
                          height: 10,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildActionButton(
                            context,
                            label: 'Apply Coupon',
                            iconPath: 'assets/images/SealPercent.png',
                            onTap: () {
                              _showApplyCouponBottomSheet(context);
                            },
                          ),
                        ),
                        const SizedBox(width: 15.0),
                        Expanded(
                          child: _buildActionButton(
                            context,
                            label: 'Cash',
                            iconPath: 'assets/images/MoneyWavy.png',
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: false,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(20.0)),
                                ),
                                builder: (BuildContext context) {
                                  return PaymentSelectionContent();
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: notifier.containercolore,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 16, right: 16),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 16,
                          ),
                          isanimation == false
                              ? CommonButton(
                                  containcolore: theamcolor,
                                  onPressed1: () {
                                    if (isanimation)
                                      return; // prevent double-tap
                                    final amt = double.tryParse(
                                            amountcontroller.text) ??
                                        0;
                                    if (amt > maxprice) {
                                      setState(() {
                                        amountcontroller.clear();
                                        toast = 1;
                                      });
                                    } else if (amt < minprice) {
                                      setState(() {
                                        amountcontroller.clear();
                                        toast = 2;
                                      });
                                    } else {
                                      setState(() {
                                        isanimation = true;
                                        loadertimer = true;
                                        offerpluse = false;
                                      });
                                      // Dispose stale controller before requesttime() creates a new one
                                      if (controller != null &&
                                          !isControllerDisposed) {
                                        controller!.dispose();
                                        isControllerDisposed = true;
                                        controller = null;
                                      }
                                      requesttime();
                                      orderfunction();
                                    }
                                  },
                                  context: context,
                                  txt1:
                                      "Book for ${currencyy ?? globalcurrency}${amountcontroller.text}")
                              : AnimatedBuilder(
                                  animation: controller!,
                                  builder: (context, child) {
                                    return SizedBox(
                                      height: 49,
                                      width: double.infinity,
                                      child: ElevatedButton(
                                        style: ButtonStyle(
                                          padding: const WidgetStatePropertyAll(
                                              EdgeInsets.zero),
                                          elevation:
                                              const WidgetStatePropertyAll(0),
                                          overlayColor:
                                              const WidgetStatePropertyAll(
                                                  Colors.transparent),
                                          backgroundColor:
                                              WidgetStatePropertyAll(
                                                  theamcolor.withOpacity(0.4)),
                                          shape: WidgetStatePropertyAll(
                                            RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                            ),
                                          ),
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            setState(() {
                                              if (double.parse(
                                                      amountcontroller.text) >
                                                  maxprice) {
                                                amountcontroller.clear();
                                                toast = 1;
                                                print("fffff");
                                              } else if (double.parse(
                                                      amountcontroller.text) <
                                                  minprice) {
                                                amountcontroller.clear();
                                                toast = 2;
                                                print("hhhhh");
                                              } else {
                                                if (offerpluse == true &&
                                                    !isanimation) {
                                                  if (controller != null &&
                                                      !isControllerDisposed) {
                                                    controller!.dispose();
                                                    isControllerDisposed = true;
                                                    controller = null;
                                                  }
                                                  isanimation = true;
                                                  loadertimer = true;
                                                  offerpluse = false;
                                                  requesttime();
                                                  orderfunction();
                                                } else {}
                                              }

                                              if (double.parse(
                                                      amountcontroller.text) >
                                                  maxprice) {
                                                amountcontroller.clear();
                                                amountcontroller.text =
                                                    maxprice.toString();
                                                toast = 1;
                                                print("fffff");
                                              } else if (double.parse(
                                                      amountcontroller.text) <
                                                  minprice) {
                                                amountcontroller.clear();
                                                amountcontroller.text =
                                                    minprice.toString();
                                                toast = 2;
                                                print("hhhhh");
                                              } else {
                                                toast = 0;
                                                dropprice = double.parse(
                                                    amountcontroller.text);
                                                mainamount =
                                                    amountcontroller.text;
                                              }
                                            });
                                          });
                                        },
                                        child: Stack(
                                          alignment: Alignment.center,
                                          clipBehavior: Clip.none,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                              child: LinearProgressIndicator(
                                                minHeight: 49,
                                                value: 1.0 - controller!.value,
                                                backgroundColor:
                                                    theamcolor.withOpacity(0.1),
                                                color: theamcolor,
                                              ),
                                            ),
                                            offerpluse == true
                                                ? Text(
                                                    "Raise fare to $currencyy${amountcontroller.text}",
                                                    style: GoogleFonts.roboto(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: Colors.black,
                                                      letterSpacing: 0.4,
                                                    ),
                                                  )
                                                : Text(
                                                    "Book for $currencyy${amountcontroller.text}",
                                                    style: GoogleFonts.roboto(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: Colors.white,
                                                      letterSpacing: 0.4,
                                                    ),
                                                  ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                          homeApiController.homeapimodel!.runnigRide!.isEmpty
                              ? SizedBox()
                              : homeApiController.homeapimodel!.runnigRide![0]
                                          .biddingRunStatus ==
                                      0
                                  ? SizedBox()
                                  : const SizedBox(
                                      height: 10,
                                    ),
                          homeApiController.homeapimodel!.runnigRide!.isEmpty
                              ? SizedBox()
                              : homeApiController.homeapimodel!.runnigRide![0]
                                          .biddingRunStatus ==
                                      0
                                  ? SizedBox()
                                  : CommonOutLineButton(
                                      bordercolore: theamcolor,
                                      clore: theamcolor,
                                      onPressed1: () {
                                        setState(() {
                                          homeApiController
                                              .homeapimodel!
                                              .runnigRide![0]
                                              .biddingRunStatus = 0;
                                          print(
                                              "+++++ biddingRunStatus +++++ :- ${homeApiController.homeapimodel!.runnigRide![0].biddingRunStatus}");
                                          socatloadbidinfdata();
                                        });
                                      },
                                      context: context,
                                      txt1: "Driver Offers".tr),
                          const SizedBox(
                            height: 10,
                          ),
                          StatefulBuilder(
                            builder: (context, setState) {
                              return cancelloader
                                  ? Container(
                                      height: 54,
                                      width: MediaQuery.of(context).size.width,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        color: theamcolor.withAlpha(40),
                                      ),
                                      child: OutlinedButton(
                                        style: ButtonStyle(
                                          shape: MaterialStatePropertyAll(
                                            RoundedRectangleBorder(
                                              borderRadius: BorderRadius.all(
                                                Radius.circular(12),
                                              ),
                                            ),
                                          ),
                                          side: MaterialStatePropertyAll(
                                            BorderSide(
                                                color: theamcolor, width: 1.5),
                                          ),
                                        ),
                                        onPressed: null,
                                        child: const Center(
                                          child: PleaseWaitWidget(
                                              textColor: Colors.black87),
                                        ),
                                      ),
                                    )
                                  : CommonOutLineButton(
                                      bordercolore: theamcolor,
                                      clore: theamcolor,
                                      onPressed1: () {
                                        setState(() {
                                          isanimation = false;
                                          cancelloader = true;
                                          print(
                                              "++CANCEL LOADER++:- ${cancelloader}");
                                          removeRequest
                                              .removeApi(
                                                  uid: useridgloable.toString())
                                              .then(
                                            (value) {
                                              socket.emit('AcceRemoveOther', {
                                                'requestid': request_id,
                                                'driverid': calculateController
                                                    .calCulateModel!.driverId!,
                                              });
                                              Future.delayed(
                                                  Duration(microseconds: 500),
                                                  () {
                                                setState(() {
                                                  setState(() {});
                                                });
                                              });
                                              Get.back();
                                              cancelloader = false;
                                            },
                                          );
                                          if (controller != null &&
                                              controller!.isAnimating) {
                                            print("vgvgvgvgvgvgvgvgvgvgv");
                                            controller!.dispose();
                                          }
                                          cancelTimer();
                                        });
                                      },
                                      context: context,
                                      txt1: "Cancel Request".tr);
                            },
                          ),
                          const SizedBox(
                            height: 10,
                          ),
                        ],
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

  // Function to show the Apply Coupon bottom sheet
  // The corrected function to show the bottom sheet.
  void _showApplyCouponBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      // isScrollControlled is important for the keyboard to push the sheet up.
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (BuildContext context) {
        // Use a SafeArea to ensure the content is not obscured by system UI.
        return SafeArea(
          // Padding to handle the keyboard pushing the sheet up.
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: SingleChildScrollView(
                // Added SingleChildScrollView to prevent overflow
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min, // Sheet takes minimum vertical space.
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Handle/Grabber
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16.0),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    // Title
                    Text(
                      'Apply Coupons',
                      style: GoogleFonts.roboto(
                        fontSize: 20.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 25.0),

                    // Coupon Code Input Field with an 'Apply' button inside.
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Enter Coupons code',
                        hintStyle: GoogleFonts.roboto(color: Colors.grey[500]),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          borderSide:
                              BorderSide(color: Colors.grey[300]!, width: 1.0),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          borderSide:
                              BorderSide(color: Colors.grey[300]!, width: 1.0),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          borderSide: BorderSide(
                              color: Colors.blue.shade700, width: 2.0),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 14.0, horizontal: 16.0),
                        // This adds the "Apply" button inside the text field.
                        suffixIcon: Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: TextButton(
                            onPressed: () {
                              // Action for applying the code.
                              Navigator.pop(context); // Close the sheet.
                            },
                            child: Text(
                              'Apply',
                              style: GoogleFonts.roboto(
                                  color: theamcolor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16),
                            ),
                          ),
                        ),
                      ),
                      keyboardType: TextInputType.text,
                      style: GoogleFonts.roboto(
                          fontSize: 16.0, color: Colors.black),
                    ),

                    const SizedBox(height: 30.0),

                    // Offers section
                    Text(
                      'Offers',
                      style: GoogleFonts.roboto(
                        fontSize: 20.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 16.0),

                    // List of offer cards
                    _buildCouponCard(context),
                    const SizedBox(height: 16.0),
                    _buildCouponCard(context),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // A helper function to build a single coupon card widget.
  Widget _buildCouponCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '20% OFF',
                style: GoogleFonts.roboto(
                  fontSize: 20.0,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                'On First Ride Booking',
                style: GoogleFonts.roboto(
                  fontSize: 20.0,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 16.0),
              Text(
                'Available until 22 MARCH 2025',
                style: GoogleFonts.roboto(
                  fontSize: 12.0,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          // Apply button for the offer card.
          TextButton(
            onPressed: () {
              // Action for applying the offer.
              Navigator.pop(context); // Close the sheet.
            },
            child: Text(
              'Apply',
              style: GoogleFonts.roboto(
                  color: theamcolor, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ],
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

  orderfunction() {
    print("DRIVER ID:- ${calculateController.calCulateModel!.driverId!}");
    print("PICK LOCATION:- ${pickupcontroller.text}");
    print("DROP LOCATION:- ${dropcontroller.text}");
    socket.connect();

    homeWalletApiController
        .homwwalleteApi(uid: userid.toString(), context: context)
        .then(
      (value) {
        print("{{{{{[wallete}}}}}]:-- ${value["wallet_amount"]}");
        final rawW = value["wallet_amount"];
        walleteamount = rawW is num ? rawW.toDouble() : double.tryParse(rawW?.toString() ?? '0') ?? 0.0;
        print("[[[[[[[[[[[[[walleteamount]]]]]]]]]]]]]:-- ($walleteamount)");
      },
    );

    print("111111111 amountcontroller.text 111111111 ${amountcontroller.text}");

    percentValue = List.generate(4, (_) => 0.0, growable: true);
    setState(() {
      currentStoryIndex = 0;
    });

    priceyourfare = double.parse(amountcontroller.text);
    print("***price***::-(${priceyourfare})");

    addVihicalCalculateController.addvihicalcalculateApi(
      pickupadd: {
        "title": picktitle.isNotEmpty
            ? picktitle
            : (addresspickup?.toString().isNotEmpty == true
                ? addresspickup.toString()
                : pickupcontroller.text),
        "subt": picksubtitle
      },
      dropadd: {"title": droptitle, "subt": dropsubtitle},
      droplistadd: droptitlelist,
      context: context,
      uid: useridgloable.toString(),
      tot_km: "$totalkm",
      vehicle_id: vehicle_id,
      tot_minute: tot_time,
      tot_hour: tot_hour,
      m_role: mroal,
      coupon_id: couponId,
      payment_id: "$payment",
      driverid: calculateController.calCulateModel?.driverId ?? [],
      price: amountcontroller.text,
      pickup: "$latitudepick,$longitudepick",
      drop: "$latitudedrop,$longitudedrop",
      droplist: onlypass,
      bidd_auto_status: biddautostatus,
    ).then(
      (value) {
        if (value == null || value["id"] == null) return;
        setState(() {});
        request_id = value["id"].toString();
        socateempt();
      },
    );
    parcelAddVehicalCalculateController.addvihicalcalculateApi(
      pickupadd: {
        "title": picktitle.isNotEmpty
            ? picktitle
            : (addresspickup?.toString().isNotEmpty == true
                ? addresspickup.toString()
                : pickupcontroller.text),
        "subt": picksubtitle
      },
      dropadd: {"title": droptitle, "subt": dropsubtitle},
      droplistadd: droptitlelist,
      context: context,
      uid: useridgloable.toString(),
      tot_km: "$parcelTotalkm",
      vehicle_id: parcelVehicle_id,
      tot_minute: parcelTot_time,
      tot_hour: parcelTot_hour,
      m_role: mroal,
      coupon_id: couponId,
      payment_id: "$payment",
      driverid: calculateController.calCulateModel?.driverId ?? [],
      price: amountcontroller.text,
      pickup: "$latitudepick,$longitudepick",
      drop: "$latitudedrop,$longitudedrop",
      droplist: onlypass,
      bidd_auto_status: biddautostatus,
      parcel_description: '',
      receiver_name: '',
      receiver_phone: '',
    ).then(
      (value) {
        if (value == null || value["id"] == null) return;
        setState(() {});
        request_id = value["id"].toString();
        socateemptParcel();
      },
    );

    calculateController
        .calculateApi(
            context: context,
            uid: userid.toString(),
            mid: mid,
            mrole: mroal,
            pickup_lat_lon: "$latitudepick,$longitudepick",
            drop_lat_lon: "$latitudedrop,$longitudedrop",
            drop_lat_lon_list: onlypass)
        .then(
      (value) {
        dropprice = 0;
        minimumfare = 0;
        maximumfare = 0;

        if (value["Result"] == true) {
          amountresponse = "true";
          dropprice = value["drop_price"];
          minimumfare = value["vehicle"]["minimum_fare"];
          maximumfare = value["vehicle"]["maximum_fare"];
          responsemessage = value["message"];
        } else {
          amountresponse = "false";
          responsemessage = value["message"]?.toString() ?? "";
          print("jojojojojojojojojojojojojojojojojojojojojojojojo");
        }

        print("********** dropprice **********:----- $dropprice");
        print("********** minimumfare **********:----- $minimumfare");
        print("********** maximumfare **********:----- $maximumfare");
      },
    );
  }

  Widget _buildServicePanel({
    required Function(Map<String, dynamic>) onTap,
  }) {
    List<Map<String, dynamic>> services = [
      {
        "key": "Taxi Booking",
        "title": "Taxi Booking".tr,
        "image": "assets/images/taxi.png",
        "icon": "🚕",
        "color": Color(0xffEDCE0F),
        'gradient': [
          Color(0xffEDCE0F),
          Color(0xffD3A61D),
        ]
      },
      {
        "key": "Goods & Transport",
        "title": "Goods & Transport".tr,
        "image": "assets/images/goods.png",
        "icon": "📦",
        "color": Color(0xff0088FF),
        'gradient': [
          Color(0xff0088FF),
          Color(0xff757599),
        ]
      },
      {
        "key": "Poolpal Dosti",
        "title": "Poolpal Dosti".tr,
        "image": "assets/images/car_pooling.png",
        "icon": "🚗",
        "color": Color(0xffC5C6C9),
        'gradient': [
          Color(0xff615D6C),
          Color(0xff514F4F),
        ]
      },
      {
        "key": "Bus Ticket Booking",
        "title": "Bus Ticket Booking".tr,
        "image": "assets/images/yatra.png",
        "icon": "✈️",
        "color": Color(0xffFD8D91),
        'gradient': [
          Color(0xffD5545D),
          Color(0xffEA2635),
        ]
      },
      {
        "key": "Pool Yatra",
        "title": "Pool Yatra".tr,
        "image": "assets/images/bus.png",
        "icon": "🚌",
        "color": Color(0xff7AD290),
        'gradient': [
          Color(0xff5EEE83),
          Color(0xff1B8F38),
        ]
      },
      {
        "key": "Hotel Booking",
        "title": "Hotel Booking".tr,
        "image": "assets/images/hotel.png",
        "icon": "🏨",
        "color": Color(0xffA575E9),
        'gradient': [Color(0xffA575E9), Color(0xff5D4283)]
      },
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1 / 0.73,
      padding: EdgeInsets.zero,
      children: services.map((service) {
        bool isActive = service['key'] == "Taxi Booking";
        return InkWell(
          onTap: isActive ? () => onTap(service) : null,
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: Colors.white,
                  border: Border.all(
                      color: service['color'].withOpacity(isActive ? .4 : .15),
                      width: 5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      spreadRadius: 0,
                      blurRadius: isActive ? 12 : 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: ColorFiltered(
                          colorFilter: isActive
                              ? const ColorFilter.mode(
                                  Colors.transparent, BlendMode.multiply)
                              : const ColorFilter.matrix([
                                  0.2126,
                                  0.7152,
                                  0.0722,
                                  0,
                                  0,
                                  0.2126,
                                  0.7152,
                                  0.0722,
                                  0,
                                  0,
                                  0.2126,
                                  0.7152,
                                  0.0722,
                                  0,
                                  0,
                                  0,
                                  0,
                                  0,
                                  1,
                                  0,
                                ]),
                          child: Image.asset(
                            service['image']!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                            colors: isActive
                                ? service['gradient']
                                : [Colors.grey.shade400, Colors.grey.shade500],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter),
                        borderRadius: const BorderRadius.only(
                            bottomLeft: Radius.circular(20),
                            bottomRight: Radius.circular(20)),
                      ),
                      child: Center(
                        child: isActive
                            ? Text(
                                service['title']!,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  height: 1.02,
                                  letterSpacing: -0.55,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    service['title']!,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 11,
                                      height: 1.1,
                                      letterSpacing: -0.3,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    'Coming Soon',
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      color: Colors.white.withOpacity(0.85),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 10,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class RefreshData {
  final bool shouldRefresh;
  RefreshData(this.shouldRefresh);
}
── end MapScreen widget ── */
