import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/driver_detail_api_model.dart';
import '../api_model/notification_api_model.dart';
import 'calculate_api_controller.dart';

class NotificationApiController extends GetxController implements GetxService {
  NotiFicationApiModel? notiFicationApiModel;
  bool isLoading = true;

  Future notificationApi({required String uid}) async {
    Map body = {
      "uid": uid,
    };

    Map<String, String> userHeader = {
      "Content-type": "application/json",
      "Accept": "application/json"
    };

    final apiResponse = await ApiHandler.post(
      Config.baseurl + Config.notificationurl,
      context: null,
      headers: userHeader,
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    print('+ + + + + Notification Api Controller + + + + + + :--- $body');
    print(
        '- - - - - Notification Api Controller - - - - - - :--- ${apiResponse.rawBody}');

    if (apiResponse.success) {
      final data = apiResponse.data;
      if (data["Result"] == true) {
        notiFicationApiModel = notiFicationApiModelFromJson(apiResponse.rawBody!);
        if (notiFicationApiModel!.result == true) {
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
    } else {
      // showToastForDuration("Somthing went wrong!.....", 2);
    }
  }
}
