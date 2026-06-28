import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/my_ride_detail_api_model.dart';
import 'calculate_api_controller.dart';

class MyRideDetailApiController extends GetxController implements GetxService {
  MyRideDetailApiModel? myRideDetailApiModel;
  bool isLoading = true;

  Future mydetailApi(
      {context,
      required String uid,
      required String request_id,
      required String status}) async {
    Map body = {
      "uid": uid,
      "request_id": request_id,
      "status": status,
    };

    Map<String, String> userHeader = {
      "Content-type": "application/json",
      "Accept": "application/json"
    };

    final apiResponse = await ApiHandler.post(
      Config.baseurl + Config.myridedetail,
      context: context,
      headers: userHeader,
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    print('+ + + + + MyRideDetailApiController + + + + + + :--- $body');
    print(
        '- - - - - MyRideDetailApiController - - - - - - :--- ${apiResponse.rawBody}');

    if (apiResponse.success) {
      final data = apiResponse.data;
      if (data["Result"] == true) {
        myRideDetailApiModel = myRideDetailApiModelFromJson(apiResponse.rawBody!);
        if (myRideDetailApiModel!.result == true) {
          isLoading = false;
          update();
          return data;
        } else {
          showToastForDuration("${data["message"]}", 3);
          isLoading = false;
          update();
          return data;
        }
      } else {
        showToastForDuration("${data["message"]}", 3);
        isLoading = false;
        update();
        return data;
      }
    } else {
      isLoading = false;
      update();
    }
  }
}
