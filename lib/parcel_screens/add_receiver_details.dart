import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/api_code/home_wallet_api_controller.dart';
import 'package:poolpal/api_code_goods/get_receiver_controller.dart';
import 'package:poolpal/api_code_goods/parcel_add_vehical_api_controller.dart';
import 'package:poolpal/api_code_goods/parcel_calculate_api_controller.dart';
import 'package:poolpal/app_screen/counter_bottom_sheet.dart';
import 'package:poolpal/app_screen/map_screen.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/common_parcel_flow_screen.dart';
import 'package:poolpal/common_code/custom_button_widget.dart';
import 'package:poolpal/common_code/tip_controller.dart';
import 'package:poolpal/parcel_screens/parcel_home_screen.dart';

class AddReceiverDetailsBottomSheet extends StatefulWidget {
  final String couponId;
  final String payment;
  final List<int>? driverId;
  const AddReceiverDetailsBottomSheet(
      {super.key,
      required this.couponId,
      required this.payment,
      this.driverId});

  @override
  _AddReceiverDetailsBottomSheetState createState() =>
      _AddReceiverDetailsBottomSheetState();
}

class _AddReceiverDetailsBottomSheetState
    extends State<AddReceiverDetailsBottomSheet> {
  bool _saveInformation = false;
  ParcelAddVehicalCalculateController addVihicalCalculateController =
      Get.find();

  ParcelCalculateApiController parcelCalculateApiController = Get.find();

  HomeWalletApiController homeWalletApiController =
      Get.put(HomeWalletApiController());

  TipController tipController = Get.put(TipController());
  GetReceiverController getReceiverController =
      Get.put(GetReceiverController());

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  socateempt() {
    socket.emit('parcel_delivery_request', {
      'requestid':
          addVihicalCalculateController.addParcelVehicalCalculateModel!.id,
      'driverid': parcelCalculateApiController.parcelCalculateModel!.driverId,
      'c_id': parcel_useridgloable
    });
  }

  @override
  void initState() {
    super.initState();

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
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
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
            Row(
              children: [
                Checkbox(
                  value: _saveInformation,
                  onChanged: (bool? newValue) {
                    setState(() {
                      _saveInformation = newValue ?? false;
                    });
                  },
                  activeColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Text(
                  'Save this information',
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: GradientButton(
                onPressed: () {
                  tipController.selectedTip.value = 0;
                  parcelTipPrice = 0.0;

                  homeWalletApiController
                      .homwwalleteApi(
                          uid: parcel_useridgloable.toString(),
                          context: context)
                      .then(
                    (value) {
                      print("{{{{{[wallete}}}}}]:-- ${value["wallet_amount"]}");
                      walleteamount = double.parse(value["wallet_amount"]);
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
                  print("99999999999999999999999999 :- ${widget.driverId}");

                  print("222222mroal22222222 :- $mroal");

                  percentValue = List.generate(4, (_) => 0.0, growable: true);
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
                                : (addresspickup?.toString().isNotEmpty == true
                                    ? addresspickup.toString()
                                    : ""),
                            "subt": picksubtitle
                          },
                          dropadd: {"title": droptitle, "subt": dropsubtitle},
                          droplistadd: droptitlelist,
                          context: context,
                          uid: parcel_useridgloable.toString(),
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
                          pickup: "$latitudepick,$longitudepick",
                          drop: "$latitudedrop,$longitudedrop",
                          droplist: onlypass,
                          parcel_description: 'Parcel',
                          receiver_name: nameController.text,
                          receiver_phone: phoneController.text)
                      .then(
                    (value) {
                      print("+++++${value["id"]}");
                      setState(() {});

                      parcel_request_id = value["id"].toString();
                      socateempt();
                    },
                  );
                  parcelcommonbottomsheetrequestsend(
                      context: context, uid: parcel_useridgloable.toString());

                  // Get.back();
                },
                text: 'Confirm',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
