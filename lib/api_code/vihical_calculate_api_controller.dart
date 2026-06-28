import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/vihical_calculte_api_model.dart';

class VihicalCalculateController extends GetxController implements GetxService {
  VihicalCalculateModel? vihicalCalculateModel;
  bool isLoading = false;

  Future vihicalcalculateApi(
      {context,
      required String uid,
      required String mid,
      required String pickup_lat_lon,
      required String drop_lat_lon,
      required List drop_lat_lon_list}) async {
    isLoading = true;
    update();

    final body = {
      "uid": uid,
      "mid": mid,
      "pickup_lat_lon": pickup_lat_lon,
      "drop_lat_lon": drop_lat_lon,
      "drop_lat_lon_list": drop_lat_lon_list,
    };

    print('+ + + + + VihicalCalCulate Url + + + + + + :--- ${Config.baseurl + Config.vihicalcalculate}');
    print('+ + + + + VihicalCalCulate + + + + + + :--- $body');

    final response = await ApiHandler.post(
      Config.baseurl + Config.vihicalcalculate,
      context: context,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    isLoading = false;
    update();

    if (!response.success || response.data == null) {
      return {"Result": false, "message": response.message};
    }

    final data = response.data;
    print('- - - - - VihicalCalCulate - - - - - - :--- $data');

    if (data["Result"] == true) {
      vihicalCalculateModel = vihicalCalculateModelFromJson(response.rawBody ?? '');
      update();
    }
    return data;
  }
}
