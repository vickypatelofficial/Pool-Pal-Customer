import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/api_code/calculate_api_controller.dart';
import 'package:poolpal/api_model/parcel_receiver_model.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';

class GetReceiverController extends GetxController implements GetxService {
  PreviousReceiverModel? previousReceiverModel;

  Future getReceiverDetails({
    context,
    required String uid,
  }) async {
    final body = {"uid": uid};

    final response = await ApiHandler.post(
      Config.baseurl + Config.getreceiverparcel,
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
      previousReceiverModel = previousReceiverModelFromJson(response.rawBody ?? '');
      if (previousReceiverModel!.result == true) {
        update();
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
