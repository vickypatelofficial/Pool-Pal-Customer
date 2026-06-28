// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:poolpal/common_code/common_button.dart' show showAppToast;
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import 'package:poolpal/api_model/all_service_request_model.dart';

class RideServiceController extends GetxController {
  final Rx<AllServiceRequestModel?> serviceRequest =
      Rx<AllServiceRequestModel?>(null);

  final RxBool isLoading = false.obs;
  bool _inFlight = false;

  /// Fetch All Ride / Parcel / Taxi Services
  Future<bool> fetchAllServiceRequests({
    required String uid,
    required String status, // upcoming | completed | cancelled
    required String bookingType, // taxi | parcel
  }) async {
    if (_inFlight) return false;
    _inFlight = true;
    try {
      isLoading.value = true;

      final apiResponse = await ApiHandler.post(
        "${Config.baseurl}all_service_request",
        context: null,
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode({
          "uid": uid,
          "status": status,
          "booking_type": bookingType,
        }),
        showErrorSnackbar: false,
      );

      debugPrint("📌 All Service API Response: ${apiResponse.rawBody}");

      if (apiResponse.success) {
        final model = allServiceRequestModelFromJson(apiResponse.rawBody!);

        // Backend returns Result:false when the list is empty — treat it as
        // a valid "no records" response, not an error.
        serviceRequest.value = model;
        if (model.result == true ||
            (model.requestList != null && model.requestList!.isEmpty)) {
          return true;
        } else {
          debugPrint("⚠️ API Error: ${model.message ?? "No data found"}");
          return false;
        }
      } else {
        // Don't show error toast for server errors
        // showAppToast("Server error: ${apiResponse.statusCode}");
        debugPrint("⚠️ Server Error: ${apiResponse.statusCode}");
        return false;
      }
    } catch (e, s) {
      print(e);
      print(s);
      // Don't show error toast for exceptions
      // showAppToast("⚠ Error: $e");
      debugPrint("⚠️ Exception Error: $e");
      return false;
    } finally {
      isLoading.value = false;
      _inFlight = false;
    }
  }
}
