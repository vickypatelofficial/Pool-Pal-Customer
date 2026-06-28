import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/api_code/calculate_api_controller.dart';
import 'package:poolpal/api_model/parcel_module_calculate_api_model.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';

class ParcelModualCalculateController extends GetxController
    implements GetxService {
  ParcelModualCalculateApiModel? parcelModualCalculateApiModel;
  bool isLoading = false; // default false

  Future<dynamic> modualcalculateApi({
    required String uid,
    required String mid,
    required String weight,
    required String pickup_lat_lon,
    required String drop_lat_lon,
    required List drop_lat_lon_list,
    context,
  }) async {
    try {
      // Start loading
      isLoading = true;
      update();

      final url = Config.baseurl + Config.parcelmodualcalculate;
      final Map<String, dynamic> body = {
        "uid": uid,
        "mid": mid,
        "weight": weight,
        "pickup_lat_lon": pickup_lat_lon,
        "drop_lat_lon": drop_lat_lon,
        "drop_lat_lon_list": drop_lat_lon_list,
      };

      final Map<String, String> headers = {
        "Content-Type": "application/json",
        "Accept": "application/json",
      };

      print('🌐 API URL: $url');
      print('📦 Request Body: $body');

      final apiResponse = await ApiHandler.post(
        url,
        context: context,
        headers: headers,
        body: jsonEncode(body),
        showErrorSnackbar: false,
      );

      print('📩 Response Status: ${apiResponse.statusCode}');
      print('📩 Response Body: ${apiResponse.rawBody}');

      if (apiResponse.success) {
        final data = apiResponse.data;

        if (data["Result"] == true) {
          parcelModualCalculateApiModel =
              parcelModualCalculateApiModelFromJson(apiResponse.rawBody!);

          if (parcelModualCalculateApiModel?.result == true) {
            // showToastForDuration("${data["message"]}", 3);
            return data;
          } else {
            showToastForDuration("${data["message"]}", 3);
            return null;
          }
        } else {
          showToastForDuration("${data["message"]}", 3);
          return data;
        }
      } else {
        showToastForDuration("Server error: ${apiResponse.statusCode}", 3);
        return null;
      }
    } catch (e, stacktrace) {
      print("❌ Exception in modualcalculateApi: $e");
      print(stacktrace);
      showToastForDuration("⚠️ Something went wrong! Please try again.", 3);
      return null;
    } finally {
      // Always stop loading
      isLoading = false;
      update();
    }
  }
}
