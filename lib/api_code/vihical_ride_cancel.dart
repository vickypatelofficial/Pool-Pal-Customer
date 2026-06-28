import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/vihical_cancel_ride_api_model.dart';
import 'calculate_api_controller.dart';

class VihicalCancelRideApiController extends GetxController
    implements GetxService {
  VihicalRideCancelModel? vihicalRideCancelModel;

  /// Loading state
  bool isLoading = false;

  Future vihicalcancelapi({
    context,
    required String uid,
    required String lat,
    required String lon,
    required String cancel_id,
    required String request_id,
  }) async {
    isLoading = true;
    update();

    final body = {
      "uid": uid,
      "request_id": request_id,
      "cancel_id": cancel_id,
      "lat": lat,
      "lon": lon
    };

    print('+ + + vehicle_ride_cancel Body + + + : $body');

    final response = await ApiHandler.post(
      Config.baseurl + Config.vihicalcancelride,
      context: context,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    print('- - - vehicle_ride_cancel Response - - - : ${response.rawBody}');

    isLoading = false;
    update();

    if (!response.success || response.data == null) {
      showToastForDuration("Something went wrong!", 1);
      return null;
    }

    final data = response.data;

    if (data["Result"] == true) {
      vihicalRideCancelModel = vihicalRideCancelModelFromJson(response.rawBody ?? '');
      showToastForDuration("${data["message"]}", 1);
    } else {
      showToastForDuration("${data["message"]}", 1);
    }
    return data;
  }
}
