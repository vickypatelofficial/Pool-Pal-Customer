import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/api_code/calculate_api_controller.dart';
import 'package:poolpal/api_model/parcel_calculate_model.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';

class ParcelCalculateApiController extends GetxController
    implements GetxService {
  ParcelCalculateModel? parcelCalculateModel;
  bool isLoading = false;

  Future vihicalcalculateApi(
      {context,
      required String uid,
      required String mid,
      required String weight,
      required String pickup_lat_lon,
      required String drop_lat_lon,
      required List drop_lat_lon_list}) async {
    isLoading = true;
    update();
    Map body = {
      "uid": uid,
      "mid": mid,
      "weight": weight,
      "pickup_lat_lon": pickup_lat_lon,
      "drop_lat_lon": drop_lat_lon,
      "drop_lat_lon_list": drop_lat_lon_list,
    };

    Map<String, String> userHeader = {
      "Content-type": "application/json",
      "Accept": "application/json"
    };

    print(
        '+ + + + + ParcelCalCulate Url + + + + + + :--- ${Config.baseurl + Config.parcelcalculate}');
    print('+ + + + + ParcelCalCulate + + + + + + :--- $body');

    final apiResponse = await ApiHandler.post(
      Config.baseurl + Config.parcelcalculate,
      context: context,
      headers: userHeader,
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    print('- - - - - ParcelCalCulate - - - - - - :--- ${apiResponse.rawBody}');

    if (apiResponse.success) {
      final data = apiResponse.data;
      if (data["Result"] == true) {
        parcelCalculateModel = parcelCalculateModelFromJson(apiResponse.rawBody!);
        if (parcelCalculateModel!.result == true) {
          isLoading = false;
          update();
          // Get.offAll(BoardingPage());
          // update();
          // showToastForDuration("${data["message"]}", 2);
          return data;
        } else {
          isLoading = false;
          update();
          // showToastForDuration("${data["message"]}", 2);
          return data;
        }
      } else {
        isLoading = false;
        update();
        // showToastForDuration("${data["message"]}", 2);
        return data;
      }
    } else {
      // showToastForDuration("Somthing went wrong!.....", 2);
      isLoading = false;
      update();
    }
  }
}
