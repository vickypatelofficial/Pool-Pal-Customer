import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/api_code/calculate_api_controller.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/mag91_api_model.dart';

class MasgapiController extends GetxController implements GetxService {
  MsgApiModel? msgApiModel;

  RxBool isLoading = false.obs;

  Future msgApi({
    required String mobilenumber,
    context,
    String appSignature = '',
  }) async {
    try {
      isLoading.value = true;

      final body = <String, dynamic>{"phoneno": mobilenumber};
      if (appSignature.isNotEmpty) {
        body["app_signature"] = appSignature;
      }

      final response = await ApiHandler.post(
        Config.baseurl + Config.msgapi,
        context: context,
        headers: {
          "Content-type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(body),
        showErrorSnackbar: false,
      );

      if (!response.success || response.data == null) {
        showToastForDuration("Something went wrong!", 1);
        return;
      }

      final data = response.data;

      if (data["Result"] == true) {
        msgApiModel = msgApiModelFromJson(response.rawBody ?? '');
        update();
        showToastForDuration("${data["message"]}", 1);
      } else {
        showToastForDuration("${data["message"]}", 1);
      }
    } catch (e) {
      showToastForDuration("An error occurred!", 1);
    } finally {
      isLoading.value = false;
    }
  }
}
