import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import 'calculate_api_controller.dart';

class VihicalMidtripCancelApiController extends GetxController
    implements GetxService {
  bool isLoading = false;

  // Surfaced for UI: prorated fare + km the backend computed.
  double? partialFare;
  double? originalFare;
  double? distanceCoveredKm;
  String? driverId;

  Future midtripCancelApi({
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
      "lon": lon,
    };

    print('+ + + veh_ride_cancel_midtrip Body + + + : $body');

    final response = await ApiHandler.post(
      Config.baseurl + Config.vihicalmidtripcancel,
      context: context,
      headers: {
        "Content-type": "application/json",
        "Accept": "application/json"
      },
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    print(
        '- - - veh_ride_cancel_midtrip Response - - - : ${response.rawBody}');

    isLoading = false;
    update();

    if (!response.success || response.data == null) {
      showToastForDuration("Something went wrong!", 1);
      return null;
    }

    final data = response.data;

    if (data["Result"] == true) {
      partialFare = (data["partial_fare"] as num?)?.toDouble();
      originalFare = (data["original_fare"] as num?)?.toDouble();
      distanceCoveredKm = (data["distance_covered_km"] as num?)?.toDouble();
      driverId = data["driverid"]?.toString();
      showToastForDuration("${data["message"]}", 1);
    } else {
      showToastForDuration("${data["message"]}", 1);
    }
    return data;
  }
}
