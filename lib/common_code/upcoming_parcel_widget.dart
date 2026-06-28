import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/api_code/upcoming_request_controller.dart';
import 'package:poolpal/api_model/all_request_api_model.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
// RideCompletePaymentScreen disabled - redirect to home instead
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/common_code/please_wait_widget.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/common_parcel_flow_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/parcel_screens/parcel_driver_details_screen.dart';
import 'package:poolpal/parcel_screens/parcel_home_screen.dart';
import 'package:poolpal/timer_screen.dart';

class UpcomingParcelWidget extends StatefulWidget {
  final String uid;

  const UpcomingParcelWidget({super.key, required this.uid});

  @override
  State<UpcomingParcelWidget> createState() => _UpcomingParcelWidgetState();
}

class _UpcomingParcelWidgetState extends State<UpcomingParcelWidget> {
  final UpcomingRequestController controller = Get.find();
  final GlobalParcelDriverAcceptClass globalDriverAcceptClass = Get.find();
  // String? userId;
  bool isCardLoading = false;

  @override
  void initState() {
    super.initState();
    // initUser();

    print("User Id Provided: ${widget.uid}");

    // WidgetsBinding.instance.addPostFrameCallback((_) {
    // controller.upcomingParcelRequestApi(uid: widget.uid);
    // });
  }

  // // 🔹 Load UID first → then call API
  // void initUser() async {
  //   userId = await loadUserId();

  //   if (userId != null) {
  //     print("User ID Loaded: $userId");

  //     // API CALL
  //     WidgetsBinding.instance.addPostFrameCallback((_) {
  //       controller.upcomingParcelRequestApi(uid: userId!);
  //     });
  //   } else {
  //     print("User ID not found");
  //   }
  // }

  // Future<String?> loadUserId() async {
  //   try {
  //     SharedPreferences preferences = await SharedPreferences.getInstance();
  //   var uid = preferences.getString("userLogin");

  //     if (uidData == null) {
  //       debugPrint("⚠️ No userLogin found in SharedPreferences.");
  //       return null;
  //     }

  //     final decoded = jsonDecode(uidData);
  //     final userId = decoded["id"];

  //     if (userId == null) {
  //       debugPrint("⚠️ userId missing inside userLogin JSON.");
  //       return null;
  //     }

  //     return userId.toString();
  //   } catch (e, s) {
  //     debugPrint("❌ Error loading userId: $e");
  //     debugPrint("❌ Error loading userId: $s");
  //     return null;
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Obx(() {
          if (controller.isLoading.value) {
            return _loadingCard();
          }

          final data = controller.allParcelRequestDataModelupcoming.value;

          if (data == null ||
              data.reuqestList == null ||
              data.reuqestList!.isEmpty) {
            return _loadingCard();
          }

          // Filter out pending (status "0"), completed (status "7") and cancelled (status "8", "9") rides
          // Only show rides where driver has accepted (status 1-6)
          final activeRides = data.reuqestList!.where((ride) {
            final status = ride.status?.toString() ?? "0";
            // Status 0 = pending/no driver, 7 = completed, 8/9 = cancelled
            return status != "0" && status != "7" && status != "8" && status != "9";
          }).toList();

          if (activeRides.isEmpty) {
            return _loadingCard(); // Return empty widget if no active rides
          }

          final req = activeRides.first;

          return InkWell(
            onTap: () async {
              _handleTap(context, req, data);
            },
            child: _buildCard(req),
          );
        }),
        if (isCardLoading)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.35),
              child: Center(
                child: const PleaseWaitWidget(
                  textColor: Colors.white,
                ),
              ),
            ),
          )
      ],
    );
  }

  // -------------------------------------------------------------------
  //                    TAP HANDLING
  // -------------------------------------------------------------------
  void _handleTap(
      BuildContext context, ReuqestList req, AllRequestDataModel data) async {
    setState(() => isCardLoading = true);

    await Future.delayed(const Duration(milliseconds: 300)); // smooth feel
    _fillCommonVariables(req);

    print("UpcomingParcelWidget: Handling tap for status: ${req.status}");

    switch (req.status.toString()) {
      case "1":
      case "2":
        _openDriverAccept(context, req, data);
        break;

      case "3":
        parcel_otpstatus = true;
        _openDriverAccept(context, req, data);
        break;

      case "4":
        // Driver arrived - show OTP screen
        parcel_otpstatus = true;
        _openDriverAccept(context, req, data);
        break;

      case "5":
      case "6":
        _openStartRide(context, req);
        break;

      case "7":
        _openPayment(context, req, data);
        break;

      default:
        print("UpcomingParcelWidget: Unknown status ${req.status}");
    }

    // remove loading once screen opens
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => isCardLoading = false);
    });
  }

  // -------------------------------------------------------------------
  //                  COMMON VARIABLES
  // -------------------------------------------------------------------
  void _fillCommonVariables(ReuqestList req) {
    parcel_driver_id = req.dId.toString();
    parcelVehicalname = req.vehicleName ?? "";
    parcelVehicalimage = req.vehicleImage ?? "";

    picktitle = req.pickup?.title ?? "";
    picksubtitle = req.pickup?.subtitle ?? "";
    droptitle = req.drop?.title ?? "";
    dropsubtitle = req.drop?.subtitle ?? "";

    parcelPrice = double.tryParse(req.price.toString()) ?? 0;

    parcelTot_hour = req.runTime?.hour.toString() ?? "0";
    parcelTot_time = req.runTime?.minute.toString() ?? "0";
    parcelTot_secound = req.runTime?.second.toString() ?? "0";

    parcel_request_id = req.id.toString();

    droptitlelist
      ..clear()
      ..addAll(
        (req.dropList ?? []).map(
          (e) => {"title": e["title"], "subt": e["subtitle"]},
        ),
      );
  }

  // -------------------------------------------------------------------
  //               STATUS NAVIGATION FUNCTIONS
  // -------------------------------------------------------------------

  void _openDriverAccept(
      BuildContext context, ReuqestList req, AllRequestDataModel data) {
    parcel_extratime = data.driverWaitTime.toString();

    globalDriverAcceptClass.driverdetailfunction(
      lat: double.parse(req.pickup!.latitude!),
      long: double.parse(req.pickup!.longitude!),
      d_id: req.dId.toString(),
      request_id: req.id.toString(),
      context: context,
    );
  }

  void _openStartRide(BuildContext context, ReuqestList req) {
    timervarable = (req.status.toString() == "5");

    livelat = double.parse(req.latitude.toString());
    livelong = double.parse(req.longitude.toString());
    imagenetwork = Config.fullImageUrl(req.mapImg);

    droppointstartscreen.add(
      PointLatLng(
        double.parse(req.drop!.latitude!),
        double.parse(req.drop!.longitude!),
      ),
    );

    drivername = "${req.firstName} ${req.lastName}";
    drivervihicalnumber = req.vehicleNumber ?? "";
    driverimage = Config.fullImageUrl(req.profileImage);
    driverrating = req.avgStar.toString();
    driverlanguage = req.language.toString();

    // Navigate to ParcelDriverDetailScreen instead of DriverParcelStartrideScreen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ParcelDriverDetailScreen(
          lat: double.parse(req.pickup!.latitude!),
          long: double.parse(req.pickup!.longitude!),
        ),
      ),
    );
  }

  void _openPayment(
      BuildContext context, ReuqestList req, AllRequestDataModel data) {
    parceltotal = double.parse(req.price.toString());
    parcelFinaltotal = double.parse(req.finalPrice.toString());
    parcelcoupontotal = double.parse(req.couponAmount.toString());
    parceladditionaltotal = double.parse(req.addiTimePrice.toString());
    parceladditionaltime = double.parse(req.addiTime.toString());
    parcelplatformfee = double.parse(req.platformFee.toString());
    parcelwhthercharge = double.parse(req.weatherPrice.toString());

    driverimage = Config.fullImageUrl(req.profileImage);

    // RideCompletePaymentScreen disabled - redirect to home
    // Navigator.push(
    //   context,
    //   MaterialPageRoute(
    //     builder: (_) => RideCompletePaymentScreen(
    //       requestId: req.id.toString(),
    //       bookingType: data.bookingType ?? "taxi",
    //     ),
    //   ),
    // );
    Get.offAll(BottomNavBarScreen(selectvihical: false));
  }

  // -------------------------------------------------------------------
  //                       CARD UI
  // -------------------------------------------------------------------
  Widget _buildCard(ReuqestList req) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.15),
            blurRadius: 10,
            offset: const Offset(2, 4),
          )
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipOval(
            child: Image.network(
              Config.fullImageUrl(req.vehicleImage),
              height: 32,
              width: 36,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Image.asset(
                  'assets/images/Motorcycle.png',
                  height: 32,
                  width: 36),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            "${req.firstName ?? ''} ${req.lastName ?? ''}",
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          // Column(
          //   crossAxisAlignment: CrossAxisAlignment.center,
          //   mainAxisAlignment: MainAxisAlignment.center,
          //   children: [
          //     Text(
          //       req.vehicleName ?? "Vehicle",
          //       style: TextStyle(
          // fontFamily: AppFonts.fontFamily,
          //           fontSize: 14, fontWeight: FontWeight.w600),
          //     ),
          //     Text(
          //       "₹ ${req.finalPrice ?? '0'}",
          //       style: TextStyle(
          // fontFamily: AppFonts.fontFamily,
          //           fontSize: 14, fontWeight: FontWeight.bold),
          //     ),
          //   ],
          // ),
          const SizedBox(width: 10),
          Icon(Icons.arrow_forward_ios, size: 18, color: theamcolor),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------
  //                           LOADING UI
  // -------------------------------------------------------------------
  Widget _loadingCard() {
    return const SizedBox();
  }
}
