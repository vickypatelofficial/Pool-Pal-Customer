import 'dart:convert';
import 'package:get/get.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/driver_detail_api_model.dart';
import 'calculate_api_controller.dart';

class DriverDetailApiController extends GetxController implements GetxService {
  DriverDetailApiModel? driverDetailApiModel;
  bool isLoading = true;

  Future driverdetailApi({required String d_id}) async {
    final body = {"d_id": d_id};

    final response = await ApiHandler.post(
      Config.baseurl + Config.driverdetailprofile,
      context: null,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (!response.success || response.data == null) {
      showToastForDuration("Something went wrong!", 2);
      return null;
    }

    final data = response.data;

    if (data["Result"] == true) {
      driverDetailApiModel = driverDetailApiModelFromJson(response.rawBody ?? '');
      if (driverDetailApiModel!.result == true) {
        update();
        isLoading = false;
        return data;
      } else {
        showToastForDuration("${data["message"]}", 2);
        return data;
      }
    } else {
      showToastForDuration("${data["message"]}", 2);
      return data;
    }
  }
}
