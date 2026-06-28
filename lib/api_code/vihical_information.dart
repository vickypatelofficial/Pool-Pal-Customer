import 'dart:convert';
import 'package:get/get.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/vihical_information_api_model.dart';
import 'calculate_api_controller.dart';

class VihicalInformationApiController extends GetxController
    implements GetxService {
  VihicalInFormationApiModel? vihicalInFormationApiModel;
  bool isLoading = true;

  Future vihicalinformationApi({context, required String vehicle_id}) async {
    final body = {"vehicle_id": vehicle_id};

    final response = await ApiHandler.post(
      Config.baseurl + Config.vihicalinformation,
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
      vihicalInFormationApiModel = vihicalInFormationApiModelFromJson(response.rawBody ?? '');
      if (vihicalInFormationApiModel!.result == true) {
        update();
        isLoading = false;
        return data;
      } else {
        Get.back();
        return data;
      }
    } else {
      showToastForDuration("${data["message"]}", 1);
      Get.back();
      return data;
    }
  }
}
