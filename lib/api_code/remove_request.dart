import 'dart:convert';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/remove_request_api_model.dart';

class RemoveRequest extends GetxController implements GetxService {
  RemoveVihicalRequest? removeVihicalRequest;
  bool isLoading = true;

  Future removeApi({required String uid, bool silent = false}) async {
    final body = {"uid": uid};

    final response = await ApiHandler.post(
      Config.baseurl + Config.removerequestapi,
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
      removeVihicalRequest = removeVihicalRequestFromJson(response.rawBody ?? '');
      if (removeVihicalRequest!.result == true) {
        isLoading = false;
        if (!silent) {
          Fluttertoast.showToast(msg: "${removeVihicalRequest!.message}");
        }
        update();
        return data;
      }
    }
    return null;
  }
}
