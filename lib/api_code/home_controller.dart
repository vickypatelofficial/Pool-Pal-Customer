import 'dart:convert';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/common_code/common_button.dart' show showAppToast;
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/home_api_model.dart';

class HomeApiController extends GetxController implements GetxService {
  HomeModel? homeapimodel;
  bool isLoading = true;

  Future homeApi(
      {required String uid, required String lat, required String lon}) async {
    final body = {"uid": uid, "lat": lat, "lon": lon};

    print('+ + + + + HomeApi + + + + + + :--- $body');

    final response = await ApiHandler.post(
      Config.baseurl + Config.home,
      context: null,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    isLoading = false;
    update();

    if (!response.success || response.data == null) {
      showAppToast(response.message);
      return null;
    }

    final data = response.data;
    print('- - - - - HomeApi - - - - - - :--- $data');

    if (data["Result"] == true) {
      homeapimodel = homeModelFromJson(response.rawBody ?? '');
      if (homeapimodel!.result == true) {
        final preferences = await SharedPreferences.getInstance();
        preferences.setString(
            "currenci", jsonEncode(data["general"]["site_currency"]));
        update();
        return data;
      } else {
        showAppToast("${homeapimodel!.message}");
        return data;
      }
    } else {
      showAppToast("${data["message"]}");
      return data;
    }
  }
}
