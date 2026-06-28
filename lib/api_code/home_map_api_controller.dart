import 'dart:convert';

import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/home_map_api_model.dart';
import 'calculate_api_controller.dart';

class HomeMapController extends GetxController implements GetxService {
  HomeMapApiModel? homeMapApiModel;

  Future homemapApi(
      {context,
      required String mid,
      required String lat,
      required String lon}) async {
    final body = {
      "mid": mid,
      "lat": lat,
      "lon": lon,
    };

    print('+ + + + + HomeMapApi + + + + + + :--- $body');

    final response = await ApiHandler.post(
      Config.baseurl + Config.homemap,
      context: context,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (!response.success || response.data == null) {
      return {"Result": false, "message": response.message};
    }

    final data = response.data;
    print('- - - - - HomeMapApi - - - - - - :--- $data');

    if (data["Result"] == true) {
      homeMapApiModel = homeMapApiModelFromJson(response.rawBody ?? '');
      update();
    } else {
      showToastForDuration("${data["message"]}", 3);
    }
    return data;
  }
}
