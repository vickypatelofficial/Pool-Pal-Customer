import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/add_vihical_api_model.dart';
import 'calculate_api_controller.dart';

class AddVihicalCalculateController extends GetxController
    implements GetxService {
  AddVihicalCalculateModel? addVihicalCalculateModel;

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
      required List droplist}) async {
    final body = {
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
    };

    print('+ + + + + AddVihicalCalCulate + + + + + + :--- $body');

    final response = await ApiHandler.post(
      Config.baseurl + Config.addvihicalcalculate,
      context: context,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (!response.success || response.data == null) {
      showToastForDuration(response.message, 2);
      return null;
    }

    final data = response.data;
    print('- - - - - AddVihicalCalCulate - - - - - - :--- $data');

    if (data["Result"] == true) {
      addVihicalCalculateModel =
          addVihicalCalculateModelFromJson(response.rawBody ?? '');
      update();
      return data;
    } else {
      showToastForDuration("${data["message"]}", 2);
      return data;
    }
  }
}
