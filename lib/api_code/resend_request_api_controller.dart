import 'dart:convert';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/resend_api_model.dart';

class ResendRequestApiController extends GetxController implements GetxService {
  ResendRequest? resendRequest;
  bool isLoading = true;

  Future resendrequestApi(
      {required String uid, required List driverid, required int tip}) async {
    final body = {"uid": uid, "driverid": driverid, 'tip': tip};

    final response = await ApiHandler.post(
      Config.baseurl + Config.resendrequestapi,
      context: null,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (!response.success || response.data == null) {
      return null;
    }

    final data = response.data;

    if (data["Result"] == true) {
      resendRequest = resendRequestFromJson(response.rawBody ?? '');
      if (resendRequest!.result == true) {
        isLoading = false;
        update();
        return data;
      }
    }
    return data;
  }
}
