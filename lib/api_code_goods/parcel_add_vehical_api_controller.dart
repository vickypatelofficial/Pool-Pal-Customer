import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/api_code/calculate_api_controller.dart';
import 'package:poolpal/api_model/add_parcel_vehicle_model.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';

class ParcelAddVehicalCalculateController extends GetxController
    implements GetxService {
  AddParcelVehicleModel? addParcelVehicalCalculateModel;

  Future addvihicalcalculateApi(
      {context,
      required String uid,
      required String bidd_auto_status,
      required String payment_id,
      required String coupon_id,
      required String m_role,
      required String tot_km,
      required String vehicle_id,
      required String tot_hour,
      required String tot_minute,
      required List droplistadd,
      required Map dropadd,
      required Map pickupadd,
      required List driverid,
      required String price,
      required String pickup,
      required String drop,
      required String parcel_description,
      required String receiver_name,
      required String receiver_phone,
      required List droplist}) async {
    Map body = {
      "uid": uid,
      "driverid": driverid,
      "price": price,
      "tot_km": tot_km,
      "pickup": pickup,
      "drop": drop,
      "droplist": droplist,
      "pickupadd": pickupadd,
      "dropadd": dropadd,
      "droplistadd": droplistadd,
      "tot_hour": tot_hour,
      "tot_minute": tot_minute,
      "vehicle_id": vehicle_id,
      "payment_id": payment_id,
      "m_role": m_role,
      "coupon_id": coupon_id,
      "bidd_auto_status": bidd_auto_status,
      "parcel_weight": 15,
      "parcel_description": parcel_description,
      "receiver_name": receiver_name,
      "receiver_phone": receiver_phone,
      "receiver_country_code": "+91"
    };

    Map<String, String> userHeader = {
      "Content-type": "application/json",
      "Accept": "application/json"
    };

    print('+ + + + + AddVihicalCalCulate + + + + + + :--- $body');

    final apiResponse = await ApiHandler.post(
      Config.baseurl + Config.addparcelcalculate,
      context: context,
      headers: userHeader,
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    print('- - - - - AddVihicalCalCulate - - - - - - :--- ${apiResponse.rawBody}');

    if (apiResponse.success || apiResponse.statusCode == 201) {
      final data = apiResponse.data;
      if (data["Result"] == true) {
        addParcelVehicalCalculateModel =
            addParcelVehicleModelFromJson(apiResponse.rawBody!);
        if (addParcelVehicalCalculateModel!.result == true) {
          // Get.offAll(BoardingPage());
          update();
          // showToastForDuration("${data["message"]}", 2);
          return data;
        } else {
          // showToastForDuration("${data["message"]}", 2);
          return data;
        }
      } else {
        // showToastForDuration("${data["message"]}", 2);
        return data;
      }
    } else {
      showToastForDuration("Somthing went wrong!.....", 2);
    }
  }
}
