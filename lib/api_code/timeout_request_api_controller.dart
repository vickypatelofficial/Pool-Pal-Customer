import 'dart:convert';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/timeout_api_model.dart';

class TimeoutRequestApiController extends GetxController implements GetxService {
  TimeOutRequest? timeOutRequest;
  bool isLoading = true;

  Future timeoutrequestApi({required String uid, required String request_id}) async {
    final body = {"uid": uid, "request_id": request_id};

    final response = await ApiHandler.post(
      Config.baseurl + Config.timeoutapi,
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
      timeOutRequest = timeOutRequestFromJson(response.rawBody ?? '');
      if (timeOutRequest!.result == true) {
        isLoading = false;
        update();
      }
    }
    return data;
  }
}
