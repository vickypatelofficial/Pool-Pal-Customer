import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/payment_methods_model.dart';

class PaymentMethodsController extends GetxController {
  PaymentMethodsModel? paymentMethodsModel;
  bool isLoading = false;

  Future<bool> getRidePaymentMethods({
    required String uid,
    String? requestId,
  }) async {
    isLoading = true;
    update();

    final requestBody = <String, dynamic>{"uid": uid};
    if (requestId != null && requestId.isNotEmpty) {
      requestBody["request_id"] = requestId;
    }

    final url = "${Config.baseurl}get_ride_payment_methods";

    debugPrint("📌 Payment Methods API URL: $url");
    debugPrint("📌 Payment Methods Request Body: $requestBody");

    final response = await ApiHandler.post(
      url,
      context: null,
      headers: {"Content-Type": "application/json", "Accept": "application/json"},
      body: jsonEncode(requestBody),
      showErrorSnackbar: false,
    );

    debugPrint("📌 Payment Methods API Status Code: ${response.statusCode}");

    isLoading = false;
    update();

    if (!response.success || response.data == null) {
      debugPrint("⚠️ Server Error: ${response.statusCode}");
      return false;
    }

    final data = response.data;

    debugPrint("📌 Result: ${data["Result"]}");
    debugPrint("📌 Payment List: ${data["payment_list"]}");

    if (data["Result"] == true) {
      try {
        paymentMethodsModel = paymentMethodsModelFromJson(response.rawBody ?? '');
        debugPrint("📌 Model Created Successfully");
        debugPrint("📌 Payment List Count: ${paymentMethodsModel?.paymentList?.length ?? 0}");
        update();
        return true;
      } catch (e) {
        debugPrint("❌ Error parsing model: $e");
        return false;
      }
    } else {
      debugPrint("⚠️ API Error: ${data["message"] ?? "Failed to load payment methods"}");
      return false;
    }
  }
}
