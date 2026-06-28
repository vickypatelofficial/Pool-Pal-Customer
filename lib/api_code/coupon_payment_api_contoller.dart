import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:poolpal/common_code/common_button.dart' show showAppToast;
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/payment_api_model.dart';

class PaymentGetApiController extends GetxController implements GetxService {
  Paymentgetwayapi? paymentgetwayapi;
  bool isLoading = true;
  RxBool isUpdating = false.obs;
  bool _inFlight = false;

  Future paymentlistApi(context) async {
    if (_inFlight) return;
    _inFlight = true;
    final response = await ApiHandler.get(
      Config.baseurl + Config.payment,
      context: context,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      showErrorSnackbar: true,
    );

    if (!response.success || response.data == null) {
      _inFlight = false;
      return;
    }

    final data = response.data;

    if (data["Result"] == true) {
      paymentgetwayapi = paymentgetwayapiFromJson(response.rawBody ?? '');
      isLoading = false;
      update();
    } else {
      showAppToast("${data["message"]}");
    }
    _inFlight = false;
  }

  Future<bool> updatePaymentApi({
    required BuildContext context,
    required String uid,
    required String requestId,
    required String paymentId,
  }) async {
    isUpdating.value = true;

    final body = {
      "uid": uid,
      "request_id": requestId,
      "payment_id": paymentId,
    };

    final response = await ApiHandler.post(
      Config.baseurl + Config.changePayment,
      context: context,
      headers: {"Content-Type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    isUpdating.value = false;

    if (!response.success || response.data == null) {
      Fluttertoast.showToast(msg: "Network error occurred");
      return false;
    }

    final data = response.data;

    if (data["Result"] == true) {
      Fluttertoast.showToast(msg: "Payment updated successfully ✅");
      return true;
    } else {
      Fluttertoast.showToast(msg: "${data["message"] ?? "Failed to update payment"}");
      return false;
    }
  }
}
