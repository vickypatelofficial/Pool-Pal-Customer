import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:poolpal/api_model/razor_pay_order_id_model.dart';
import 'package:poolpal/api_model/ride_order_details_model.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';

class OrderDetailsController extends GetxController {
  final Rx<RideOrderDetailsModel?> rideOrderDetails =
      Rx<RideOrderDetailsModel?>(null);
  final Rx<RazorpayOrderResponse?> razorPayOrderIdDetails =
      Rx<RazorpayOrderResponse?>(null);
  final RxBool isLoading = false.obs;

  /// Fetch ride/parcel order details
  Future<bool> fetchOrderDetails({
    required String uid,
    required String orderId,
    required String type,
  }) async {
    try {
      isLoading.value = true;

      final apiResponse = await ApiHandler.post(
        "${Config.baseurl}${Config.getOrderDetails}",
        context: null,
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode({
          "uid": uid,
          "request_id": orderId,
          "booking_type": type,
        }),
        showErrorSnackbar: false,
      );

      debugPrint("📌 Order Details API Response: ${apiResponse.rawBody}");

      if (apiResponse.success) {
        final model = rideOrderDetailsModelFromJson(apiResponse.rawBody!);

        if (model.result == true) {
          rideOrderDetails.value = model;
          // Only fetch Razorpay order if:
          // - a valid order_id exists
          // - ride is not rejected/cancelled (status 9) or pending (status 0)
          // - there is an actual amount to pay
          final razorOrderId = model.data?.orderId;
          final rideStatus = model.data?.status;
          final customerPays = model.data?.paymentDetails?.customerPays ?? 0.0;
          final isRejectedOrCancelled = rideStatus == '9' || rideStatus == '4';
          if (razorOrderId != null &&
              razorOrderId > 0 &&
              !isRejectedOrCancelled &&
              customerPays > 0) {
            await fetchRazorOrderIdDetails(
                uid: uid, orderId: razorOrderId.toString());
          }
          return true;
        } else {
          Fluttertoast.showToast(msg: model.message ?? "Something went wrong");
          return false;
        }
      } else {
        Fluttertoast.showToast(msg: "Server error: ${apiResponse.statusCode}");
        return false;
      }
    } catch (e, s) {
      print(e);
      print(s);
      Fluttertoast.showToast(msg: "⚠ Error: $e");
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Create Razorpay order for an active ride (before ride completion).
  /// Uses request_id instead of order_id.
  ///
  /// Returns:
  ///  - "success" → Razorpay order created, proceed to payment
  ///  - "wallet_covered" → Wallet covers the amount, no payment needed
  ///  - "error" → Failed to create order
  Future<String> createRazorpayOrderForActiveRide({
    required String uid,
    required String requestId,
    String? driverId,
  }) async {
    try {
      final body = <String, dynamic>{
        "uid": uid,
        "request_id": requestId,
      };
      if (driverId != null && driverId.isNotEmpty) {
        body["d_id"] = driverId;
      }

      final apiResponse = await ApiHandler.post(
        "${Config.baseurl}${Config.createRazorpayOrderActiveRide}",
        context: null,
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(body),
        showErrorSnackbar: false,
      );

      debugPrint("📌 Active Ride Razorpay Order Response: ${apiResponse.rawBody}");

      if (apiResponse.success) {
        final model = RazorpayOrderResponse.fromJson(apiResponse.data);
        if (model.result == true) {
          razorPayOrderIdDetails.value = model;
          return "success";
        } else {
          Fluttertoast.showToast(msg: model.message ?? "Failed to create payment order");
          return "error";
        }
      } else {
        // Check if wallet covers the full amount
        final message = apiResponse.data?["message"]?.toString() ?? "";
        if (message.toLowerCase().contains("covered by wallet")) {
          return "wallet_covered";
        }
        Fluttertoast.showToast(msg: "Server error: ${apiResponse.statusCode}");
        return "error";
      }
    } catch (e, s) {
      print(e);
      print(s);
      return "error";
    }
  }

  /// Verify Razorpay payment for an active ride.
  Future<bool> verifyPaymentForActiveRide({
    required String uid,
    required String requestId,
    required String razorpayPaymentId,
    required String razorpayOrderId,
    required String razorpaySignature,
  }) async {
    try {
      final apiResponse = await ApiHandler.post(
        "${Config.baseurl}${Config.verifyPaymentActiveRide}",
        context: null,
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode({
          "uid": uid,
          "request_id": requestId,
          "razorpay_payment_id": razorpayPaymentId,
          "razorpay_order_id": razorpayOrderId,
          "razorpay_signature": razorpaySignature,
        }),
        showErrorSnackbar: false,
      );

      debugPrint("📌 Verify Active Ride Payment Response: ${apiResponse.rawBody}");

      if (apiResponse.success) {
        final data = apiResponse.data;
        if (data["Result"] == true) {
          return true;
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Payment verification failed");
          return false;
        }
      } else {
        Fluttertoast.showToast(msg: "Server error: ${apiResponse.statusCode}");
        return false;
      }
    } catch (e, s) {
      print(e);
      print(s);
      return false;
    }
  }

  Future<bool> fetchRazorOrderIdDetails({
    required String uid,
    required String orderId,
  }) async {
    try {
      // NOTE: Do NOT set isLoading here — this method is called after
      // fetchOrderDetails has already finished loading. Setting isLoading
      // would flash the loading spinner and cause the bottom button
      // (e.g. "Make Online Payment") to disappear.

      final apiResponse = await ApiHandler.post(
        "${Config.baseurl}${Config.getRazorOrderIdDetails}",
        context: null,
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode({
          "uid": uid,
          "order_id": orderId,
        }),
        showErrorSnackbar: false,
      );

      debugPrint("📌 Razor Order ID API Response: ${apiResponse.rawBody}");

      if (apiResponse.success) {
        final model = RazorpayOrderResponse.fromJson(apiResponse.data);

        if (model.result == true) {
          razorPayOrderIdDetails.value = model;
          return true;
        } else {
          return false;
        }
      } else {
        return false;
      }
    } catch (e, s) {
      print(e);
      print(s);
      return false;
    }
  }
}
