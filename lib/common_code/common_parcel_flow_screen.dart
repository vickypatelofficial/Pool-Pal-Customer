import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/api_code/resend_request_api_controller.dart';
import 'package:poolpal/api_code/vihical_driver_detail_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_add_vehical_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_calculate_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_remove_request_controller.dart';
import 'package:poolpal/app_screen/driver_detail_screen.dart';
import 'package:poolpal/app_screen/map_screen.dart';
import 'package:poolpal/app_screen/my_ride_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/common_code/location_widget.dart';
import 'package:poolpal/common_code/tip_controller.dart';
import 'package:poolpal/common_code/please_wait_widget.dart';
import 'package:poolpal/common_code/ride_confirmation_popup.dart';
import 'package:poolpal/parcel_screens/parcel_counter_bottom_sheet.dart';
import 'package:poolpal/parcel_screens/parcel_home_screen.dart';

bool cancelloader = false;

Future parcelcommonbottomsheetrequestsend(
    {required context, required String uid}) {
  socket.connect();
  ParcelRemoveRequestController removeRequest =
      Get.put(ParcelRemoveRequestController());
  ParcelCalculateApiController vihicalCalculateController =
      Get.put(ParcelCalculateApiController());
  TipController tipController = Get.put(TipController());

  ResendRequestApiController resendRequestApiController =
      Get.put(ResendRequestApiController());

  ParcelAddVehicalCalculateController addVihicalCalculateController =
      Get.put(ParcelAddVehicalCalculateController());

  // String cancel_id = "";

  return Get.bottomSheet(
      enableDrag: false,
      isDismissible: false,
      isScrollControlled: true, StatefulBuilder(
    builder: (context, setState) {
      double totalPrice = parcelPrice + parcelTipPrice;

      void updateTotal(double newTip) {
        setState(() {
          parcelTipPrice = newTip;
          totalPrice = parcelPrice + parcelTipPrice;
        });
      }

      return Container(
        // height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.only(left: 15, right: 15),
        width: Get.width,
        decoration: BoxDecoration(
          color: notifier.containercolore,
          borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(15), topRight: Radius.circular(15)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(
                height: 10,
              ),
              Container(
                height: 5,
                width: 50,
                decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(10)),
              ),
              const SizedBox(
                height: 10,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  "Matching with your rider… \ndon't go anywhere...",
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: notifier.textColor),
                ),
              ),
              const SizedBox(
                height: 8,
              ),
              const ParcelCounterBottomSheet(),
              const SizedBox(
                height: 8,
              ),
              // const ShimmerLoadingCard(),
              LocationWidget(),

              _buildTotalFareRow(totalPrice),
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          "assets/images/tip_image.png",
                          width: 52,
                          height: 52,
                        ),
                        const SizedBox(width: 10.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Add tip',
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(height: 8.0),
                              Text(
                                'Every tip helps! 100% goes to your ride partner.',
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15.0),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        _buildTipButton(context, 10, uid, () {
                          tipController.selectTip(10);
                          updateTotal(10);
                          // totalPrice = vihicalrice + amount;
                          resendRequestApiController
                              .resendrequestApi(
                                  uid: uid,
                                  driverid: vihicalCalculateController
                                      .parcelCalculateModel!.driverId!,
                                  tip: 10)
                              .then(
                            (value) {
                              print(
                                  "+++ resendrequestApi +++ :- ${value["driver_list"]}");
                              // Get.back();
                              parcelTipPrice = 10.toDouble();
                              socket.emit('vehiclerequest', {
                                'requestid': addVihicalCalculateController
                                    .addParcelVehicalCalculateModel!.id,
                                'driverid': value["driver_list"],
                                'c_id': parcel_useridgloable,
                                'tip': 10
                              });

                              print('.............Tip 10.............');
                              // socateempt();
                              // commonbottomsheetrequestsend(context: context);
                            },
                          );
                          print('Tip amount 10');
                        }),
                        const SizedBox(
                          width: 16,
                        ),
                        _buildTipButton(context, 20, uid, () {
                          tipController.selectTip(20);
                          updateTotal(20);
                          // totalPrice = vihicalrice + amount;
                          resendRequestApiController
                              .resendrequestApi(
                                  uid: uid,
                                  driverid: vihicalCalculateController
                                      .parcelCalculateModel!.driverId!,
                                  tip: 20)
                              .then(
                            (value) {
                              print(
                                  "+++ resendrequestApi +++ :- ${value["driver_list"]}");
                              // Get.back();
                              parcelTipPrice = 20.toDouble();
                              socket.emit('vehiclerequest', {
                                'requestid': addVihicalCalculateController
                                    .addParcelVehicalCalculateModel!.id,
                                'driverid': value["driver_list"],
                                'c_id': parcel_useridgloable,
                                'tip': 20
                              });

                              print('.............Tip 10.............');
                              // socateempt();
                              // commonbottomsheetrequestsend(context: context);
                            },
                          );
                          print('Tip amount 20');
                        }),
                        const SizedBox(
                          width: 16,
                        ),
                        _buildTipButton(context, 30, uid, () {
                          tipController.selectTip(30);
                          updateTotal(30);
                          // totalPrice = vihicalrice + amount;
                          resendRequestApiController
                              .resendrequestApi(
                                  uid: uid,
                                  driverid: vihicalCalculateController
                                      .parcelCalculateModel!.driverId!,
                                  tip: 30)
                              .then(
                            (value) {
                              print(
                                  "+++ resendrequestApi +++ :- ${value["driver_list"]}");
                              // Get.back();
                              parcelTipPrice = 30.toDouble();
                              socket.emit('vehiclerequest', {
                                'requestid': addVihicalCalculateController
                                    .addParcelVehicalCalculateModel!.id,
                                'driverid': value["driver_list"],
                                'c_id': parcel_useridgloable,
                                'tip': 30
                              });

                              print('.............Tip 10.............');
                              // socateempt();
                              // commonbottomsheetrequestsend(context: context);
                            },
                          );
                          print('Tip amount 30');
                        }),
                        const SizedBox(
                          width: 16,
                        ),
                        _buildTipButton(context, 40, uid, () {
                          tipController.selectTip(40);
                          updateTotal(40);
                          // totalPrice = vihicalrice + amount;
                          resendRequestApiController
                              .resendrequestApi(
                                  uid: uid,
                                  driverid: vihicalCalculateController
                                      .parcelCalculateModel!.driverId!,
                                  tip: 40)
                              .then(
                            (value) {
                              print(
                                  "+++ resendrequestApi +++ :- ${value["driver_list"]}");
                              // Get.back();
                              parcelTipPrice = 40.toDouble();
                              socket.emit('vehiclerequest', {
                                'requestid': addVihicalCalculateController
                                    .addParcelVehicalCalculateModel!.id,
                                'driverid': value["driver_list"],
                                'c_id': parcel_useridgloable,
                                'tip': 40
                              });

                              print('.............Tip 10.............');
                              // socateempt();
                              // commonbottomsheetrequestsend(context: context);
                            },
                          );
                          print('Tip amount 40');
                        }),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(
                height: 10,
              ),

              cancelloader == true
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
                              borderRadius:
                                  BorderRadius.all(Radius.circular(12)),
                            ),
                          ),
                          side: MaterialStatePropertyAll(
                            BorderSide(color: theamcolor, width: 1.5),
                          ),
                        ),
                        onPressed: null,
                        child: const Center(
                          child: PleaseWaitWidget(textColor: Colors.black87),
                        ),
                      ),
                    )
                  : CommonOutLineButton(
                      bordercolore: theamcolor,
                      clore: theamcolor,
                      onPressed1: () {
                        Get.bottomSheet(
                          StatefulBuilder(
                            builder: (context, setState) {
                              return Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    constraints: BoxConstraints(
                                      maxHeight:
                                          MediaQuery.of(context).size.height *
                                              0.85,
                                    ),
                                    width: Get.width,
                                    decoration: BoxDecoration(
                                      color: notifier.containercolore,
                                      borderRadius: const BorderRadius.only(
                                          topLeft: Radius.circular(20),
                                          topRight: Radius.circular(20)),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20),
                                      child: SingleChildScrollView(
                                        physics: const BouncingScrollPhysics(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const SizedBox(height: 20),

                                            /// Drag handle
                                            Center(
                                              child: Container(
                                                height: 5,
                                                width: 50,
                                                decoration: BoxDecoration(
                                                  color: Colors.grey
                                                      .withOpacity(0.4),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                              ),
                                            ),

                                            const SizedBox(height: 20),

                                            /// Warning Icon
                                            Container(
                                              height: 80,
                                              width: 80,
                                              decoration: BoxDecoration(
                                                color: theamcolor
                                                    .withOpacity(0.15),
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                Icons.warning_amber_rounded,
                                                color: theamcolor,
                                                size: 50,
                                              ),
                                            ),

                                            const SizedBox(height: 20),

                                            /// Title
                                            Text(
                                              "Cancel Ride Request?",
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontFamily: AppFonts.fontFamily,
                                                fontSize: 22,
                                                fontWeight: FontWeight.bold,
                                                color: notifier.textColor,
                                              ),
                                            ),

                                            const SizedBox(height: 12),

                                            /// Subtitle
                                            Text(
                                              "Your driver may already be on the way. Are you sure you want to cancel this ride?",
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontFamily: AppFonts.fontFamily,
                                                fontSize: 16,
                                                color: notifier.textColor
                                                    .withOpacity(0.8),
                                              ),
                                            ),

                                            const SizedBox(height: 30),

                                            /// Keep Searching Button
                                            CommonOutLineButton(
                                              bordercolore: theamcolor,
                                              clore: theamcolor,
                                              onPressed1: () {
                                                Get.back();
                                              },
                                              context: context,
                                              txt1: "Keep Searching",
                                            ),

                                            const SizedBox(height: 15),

                                            /// Cancel Ride Button
                                            CommonButton(
                                              containcolore: theamcolor,
                                              onPressed1: () {
                                                cancelloader = true;
                                                Get.back();
                                                removeRequest
                                                    .removeApi(
                                                        uid:
                                                            parcel_useridgloable
                                                                .toString())
                                                    .then(
                                                  (value) {
                                                    socket.emit(
                                                        'AcceRemoveOther', {
                                                      'requestid':
                                                          parcel_request_id,
                                                      'driverid':
                                                          vihicalCalculateController
                                                              .parcelCalculateModel!
                                                              .driverId!,
                                                    });
                                                    Future.delayed(
                                                        const Duration(
                                                            microseconds: 500),
                                                        () {
                                                      setState(() {
                                                        setState(() {});
                                                      });
                                                    });
                                                    Get.back();
                                                    cancelloader = false;
                                                    Future.delayed(
                                                        const Duration(
                                                            seconds: 2), () {
                                                      socket.close();
                                                      print(
                                                          'Action performed!');
                                                    });
                                                  },
                                                );
                                              },
                                              context: context,
                                              txt1: "Yes, Cancel Ride",
                                            ),

                                            const SizedBox(height: 25),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),

                                  /// Floating Close Button
                                  Positioned(
                                    top: -45,
                                    right: 10,
                                    child: InkWell(
                                      onTap: () => Get.back(),
                                      child: Container(
                                        height: 40,
                                        width: 40,
                                        decoration: BoxDecoration(
                                          color: notifier.containercolore,
                                          shape: BoxShape.circle,
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Colors.black12,
                                              blurRadius: 5,
                                              offset: Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Center(
                                          child: Icon(
                                            Icons.close,
                                            color: notifier.textColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        );
                      },
                      context: context,
                      txt1: "Cancel Request"),
              const SizedBox(
                height: 10,
              ),
            ],
          ),
        ),
      );
    },
  ));
}

Widget _buildTotalFareRow(double totalPrice) {
  return Row(
    children: [
      Text("Total Fare",
          style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              color: notifier.textColor,
              fontWeight: FontWeight.bold,
              fontSize: 16)),
      const Spacer(),
      Text("$globalcurrency $totalPrice",
          style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              color: notifier.textColor,
              fontWeight: FontWeight.bold,
              fontSize: 16)),
    ],
  );
}

Widget _buildTipButton(
    BuildContext context, int amount, String uid, VoidCallback onTap) {
  final TipController tipController = Get.find();

  return Obx(() {
    bool isSelected = tipController.selectedTip.value == amount;

    return GestureDetector(
      onTap: onTap,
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
  });
}

String drivername = "";
String drivervihicalnumber = "";
String driverlanguage = "";
String driverrating = "";
String driverimage = "";
String drivercountrycode = "";
String driverphonenumber = "";

String statusridestart = "";
String totaldropmint = "";
String totaldrophour = "";
String totaldropsecound = "";
double livelat = 0.00;
double livelong = 0.00;
String imagenetwork = "";
double tRate = 1.0;

num parceltotal = 0.00;
num parcelFinaltotal = 0.00;
num parcelcoupontotal = 0.00;
num parceladditionaltotal = 0.00;
num parcelwhthercharge = 0.00;
num parcelplatformfee = 0.00;
num parceladditionaltime = 0.00;

num parcelcashId = 0;

// List<int> drive_id_list = [];

List<PointLatLng> droppointstartscreen = [];
List listdrop = [];

class GlobalParcelDriverAcceptClass extends GetxController
    implements GetxService {
  driverdetailfunction(
      {required String d_id,
      required String request_id,
      required context,
      required double lat,
      required double long}) {
    print("object@@@@@@@1");
    // print("firt time +++:-- $driver_id");
    // print("secound time +++:-- ${driver_id.toString()}");
    // VihicalCalculateController vihicalCalculateController =
    //     Get.put(VihicalCalculateController());
    // AddVihicalCalculateController addVihicalCalculateController =
    //     Get.put(AddVihicalCalculateController());
    VihicalDriverDetailApiController vihicalDriverDetailApiController =
        Get.put(VihicalDriverDetailApiController());
    parcel_otpstatus = false;

    // late IO.Socket socket;
    //
    // socket = IO.io(Config.imageurl,<String,dynamic>{
    //   'autoConnect': false,
    //   'transports': ['websocket'],
    // });

    socket.connect();

    print("object@@@@@@@2");

    socket.on('Vehicle_Ride_Payment$parcel_useridgloable',
        (Vehicle_Ride_Payment) {
      print("++++++ /Vehicle_Ride_Payment1/ ++++ :---  $Vehicle_Ride_Payment");
      print(
          "Vehicle_Ride_Payment1 is of type: ${Vehicle_Ride_Payment.runtimeType}");
      print("Vehicle_Ride_Payment1 keys: ${Vehicle_Ride_Payment.keys}");
      print(
          "Vehicle_Ride_Payment1 total1........: ${Vehicle_Ride_Payment["ResponseCode"]}");
      print(
          "Vehicle_Ride_Payment1 total1: ${Vehicle_Ride_Payment["price_list"]}");
      print(
          "Vehicle_Ride_Payment1 total3: ${Vehicle_Ride_Payment["price_list"]["tot_price"]}");

      parceltotal = Vehicle_Ride_Payment["price_list"]["tot_price"];
      parcelFinaltotal = Vehicle_Ride_Payment["price_list"]["final_price"];
      parcelcoupontotal = Vehicle_Ride_Payment["price_list"]["coupon_amount"];
      parceladditionaltotal =
          Vehicle_Ride_Payment["price_list"]["addi_time_price"];
      parcelwhthercharge = Vehicle_Ride_Payment["price_list"]["weather_price"];
      parcelplatformfee = Vehicle_Ride_Payment["price_list"]["platform_fee"];
      parceladditionaltime =
          Vehicle_Ride_Payment["price_list"]["addi_time"] ?? 0;

      // finaltotalsecounde = parcelFinaltotal;

      var paymentList = Vehicle_Ride_Payment["payment_data"];
      if (paymentList != null &&
          paymentList is List &&
          paymentList.isNotEmpty) {
        parcelcashId = paymentList[0]['id'] ?? 0;
      } else {
        parcelcashId = 0;
      }

      print("Payment List: ${Vehicle_Ride_Payment["payment"]}");

      print("+++++(total)++++++:---- $parceltotal");
      print("+++++(Cash Id)++++++:---- $parcelcashId");
      print("+++++(finaltotal)++++++:---- $parcelFinaltotal");
      print("++++++(coupontotal)+++++:---- $parcelcoupontotal");
      print("+++++(additionaltotal)++++++:---- $parceladditionaltotal");
      print("+++++(platformfee)++++++:---- $parcelplatformfee");
      print("+++++(whthercharge)++++++:---- $parcelwhthercharge");
      // print(
      // "+++++(finaltotalsecounde finaltotalsecounde)++++++:---- $finalTotalSecounde");
    });

    socket.on('Vehicle_Ride_OTP', (Vehicle_Ride_OTP) {
      print("++++++ /Vehicle_Ride_OTP/ ++++ :---  $Vehicle_Ride_OTP");
      print("Vehicle_Ride_OTP is of type: ${Vehicle_Ride_OTP.runtimeType}");
      print("Vehicle_Ride_OTP keys: ${Vehicle_Ride_OTP.keys}");
      print("++++userid+++++: $parcel_useridgloable");

      print("++++otpstatus+++++:- $parcel_otpstatus");

      if (parcel_useridgloable.toString() ==
          Vehicle_Ride_OTP["c_id"].toString()) {
        parcel_otpstatus = Vehicle_Ride_OTP["status"];
      } else {
        parcel_otpstatus = false;
        print("++++nmnmnmnmnmnmnnnmnmn+++++:- ${parcel_otpstatus}");
      }
    });

    drivername = "";
    drivervihicalnumber = "";
    driverlanguage = "";
    driverrating = "";
    driverimage = "";

    print("object@@@@@@@3");
    print("object@@@@@@@333 (${driveridloader})");

    // driveridloader == false ? drive_id_list = vihicalCalculateController.vihicalCalculateModel!.driverId! : [];

    print("object@@@@@@@4");

    // vihicalDriverDetailApiController.vihicaldriverdetailapi(driver_list: vihicalCalculateController.vihicalCalculateModel!.driverId!,uid: useridgloable.toString(), d_id: d_id, request_id: request_id).then((value) {
    vihicalDriverDetailApiController
        .vihicaldriverdetailapi(
            uid: parcel_useridgloable.toString(),
            d_id: d_id,
            request_id: request_id)
        .then((value) {
      print("object@@@@@@@5");
      if (value["Result"] == true) {
        driveridloader == false
            ? parcelTot_hour = value["accepted_d_detail"]["tot_hour"].toString()
            : "";
        driveridloader == false
            ? parcelTot_time =
                (value["accepted_d_detail"]["driver_eta_minutes"] ?? value["accepted_d_detail"]["tot_minute"]).toString()
            : "";
        parcel_timeincressstatus =
            value["accepted_d_detail"]["status"].toString();

        livelat = double.parse(value["accepted_d_detail"]["latitude"]);
        livelong = double.parse(value["accepted_d_detail"]["longitude"]);
        imagenetwork =
            Config.fullImageUrl(value["accepted_d_detail"]["map_img"]);

        print("-----livelat---:-- $livelat");
        print("-----livelong---:-- $livelong");
        print("-----imagenetwork---:-- $imagenetwork");
        print("-----timeincressstatus---:-- $parcel_timeincressstatus");

        // socket.emit('AcceRemoveOther',{
        //   'requestid': driveridloader == false ? addVihicalCalculateController.addVihicalCalculateModel!.id : appstatusid,
        //   'driverid' : value["driverlist"],
        // });

        Get.back();

        drivername =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.firstName} ${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.lastName}";
        drivervihicalnumber =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.vehicleNumber}";
        driverlanguage =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.language}";
        driverrating =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.rating}";
        driverimage =
            Config.fullImageUrl(vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.profileImage);
        drivercountrycode =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.primaryCcode}";
        driverphonenumber =
            "${vihicalDriverDetailApiController.vihicalDriverDetailModel!.acceptedDDetail!.primaryPhoneNo}";

        if (context.mounted) {
          // Show ride confirmation popup
          RideConfirmationPopup.show(context, onDismiss: () {
            // Navigate to driver detail screen after popup is dismissed
            if (context.mounted) {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        DriverDetailScreen(lat: lat, long: long),
                  ));
            }
          });
        }
      } else {
        print("papapapapapapapapapapapappaappaapapappapapapapa");
      }
    });
  }
}
