import 'dart:convert';
import 'package:get/get.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/refer_and_earn_api_model.dart';
import '../common_code/config.dart';
import 'calculate_api_controller.dart';

class referandearnApiController extends GetxController implements GetxService {
  ReferAndEarnApiModel? referAndEarnApiModel;
  bool isLoading = true;

  Future referapi({context, required String uid}) async {
    Map body = {
      "uid": uid,
    };

    Map<String, String> userHeader = {
      "Content-type": "application/json",
      "Accept": "application/json"
    };

    print('+ + + + + referapi + + + + + + :--- $body');

    final apiResponse = await ApiHandler.post(
      Config.baseurl + Config.referearnapi,
      context: context,
      headers: userHeader,
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    print('- - - - - referapi t - - - - - - :--- ${apiResponse.rawBody}');

    if (apiResponse.success) {
      final data = apiResponse.data;
      if (data["Result"] == true) {
        referAndEarnApiModel = referAndEarnApiModelFromJson(apiResponse.rawBody!);
        if (referAndEarnApiModel!.result == true) {
          // Get.offAll(BoardingPage());
          isLoading = false;
          update();

          return data;
        } else {
          return data;
        }
      } else {
        return data;
      }
    } else {
      // showToastForDuration("Somthing went wrong!.....", 3);
    }
  }
}
