import 'dart:convert';
import 'package:get/get.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/review_api_model.dart';
import 'calculate_api_controller.dart';

class DriverReviewDetailApiController extends GetxController
    implements GetxService {
  DriverReviewApiModel? driverReviewApiModel;

  Future reviewapi(
      {context,
      required String uid,
      required String d_id,
      required String review,
      required List def_review,
      required String tot_star,
      required String request_id}) async {
    final body = {
      "uid": uid,
      "d_id": d_id,
      "review": review,
      "tot_star": tot_star,
      "request_id": request_id,
      "def_review": def_review,
    };

    final response = await ApiHandler.post(
      Config.baseurl + Config.review,
      context: context,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (!response.success || response.data == null) {
      return null;
    }

    final data = response.data;

    if (data["Result"] == true) {
      driverReviewApiModel = driverReviewApiModelFromJson(response.rawBody ?? '');
      if (driverReviewApiModel!.result == true) {
        update();
        showToastForDuration("${data["message"]}", 2);
        Get.offAll(() => BottomNavBarScreen());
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
