import 'dart:convert';
import 'package:get/get.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/modual_calculate_api_model.dart';
import 'calculate_api_controller.dart';

// ignore: camel_case_types
class Modual_CalculateController extends GetxController implements GetxService {
  ModualCalculateApiModel? modualCalculateApiModel;
  ModualCalculateApiModel? couriermodualCalculateApiModel;
  bool isLoading = true;

  Future modualcalculateApi(
      {context,
      required String uid,
      required String mid,
      required String mrole,
      required String pickup_lat_lon,
      required String drop_lat_lon,
      required List drop_lat_lon_list}) async {
    final body = {
      "uid": uid,
      "mid": mid,
      "mrole": mrole,
      "pickup_lat_lon": pickup_lat_lon,
      "drop_lat_lon": drop_lat_lon,
      "drop_lat_lon_list": drop_lat_lon_list,
    };

    final response = await ApiHandler.post(
      Config.baseurl + Config.modualcalculate,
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
      modualCalculateApiModel = modualCalculateApiModelFromJson(response.rawBody ?? '');
      if (modualCalculateApiModel!.result == true) {
        update();
        couriermodualcalculateApi(
            uid: uid,
            mid: mid,
            mrole: mrole,
            pickup_lat_lon: pickup_lat_lon,
            drop_lat_lon: drop_lat_lon,
            drop_lat_lon_list: drop_lat_lon_list);
        isLoading = false;
        return data;
      } else {
        return data;
      }
    } else {
      return data;
    }
  }

  Future couriermodualcalculateApi(
      {context,
      required String uid,
      required String mid,
      required String mrole,
      required String pickup_lat_lon,
      required String drop_lat_lon,
      required List drop_lat_lon_list}) async {
    final body = {
      "uid": uid,
      "mid": mid,
      "weight": "20",
      "pickup_lat_lon": pickup_lat_lon,
      "drop_lat_lon": drop_lat_lon,
      "drop_lat_lon_list": drop_lat_lon_list,
    };

    final response = await ApiHandler.post(
      Config.baseurl + Config.couriermodualcalculate,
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
      couriermodualCalculateApiModel = modualCalculateApiModelFromJson(response.rawBody ?? '');
      if (couriermodualCalculateApiModel!.result == true) {
        update();
        isLoading = false;
      }
    }
    return data;
  }
}
