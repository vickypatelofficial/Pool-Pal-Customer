import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:poolpal/common_code/common_button.dart' show showAppToast;
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';

class FavoritePlaceController extends GetxController {
  bool isLoading = false;

  Future<bool> addFavoritePlace({
    required String cId,
    required String placeName,
    required String type,
    required String address,
    required String latitude,
    required String longitude,
  }) async {
    try {
      isLoading = true;
      update();

      final url = "${Config.baseurl}add_favorite_place";

      // Format exactly as shown in Postman - all values as strings
      final requestBody = {
        "c_id": cId.toString().trim(),
        "place_name": placeName.trim(),
        "type": type.trim(), // Don't force lowercase - use as provided
        "address": address.trim(),
        "latitude": latitude.trim(),
        "longitude": longitude.trim(),
      };

      // Encode to JSON string (UTF-8 encoding is automatic in Dart)
      final jsonBody = jsonEncode(requestBody);

      debugPrint("📌 Add Favorite Place API URL: $url");
      debugPrint("📌 Add Favorite Place Request Body: $requestBody");
      debugPrint("📌 Request Body JSON String: $jsonBody");
      debugPrint("📌 Request Body Length: ${jsonBody.length} bytes");

      final apiResponse = await ApiHandler.post(
        url,
        context: null,
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          "Accept": "application/json",
        },
        body: jsonBody,
        showErrorSnackbar: false,
      );

      debugPrint(
          "📌 Add Favorite Place API Status Code: ${apiResponse.statusCode}");
      debugPrint("📌 Add Favorite Place API Response: ${apiResponse.rawBody}");

      if (apiResponse.success) {
        final data = apiResponse.data;

        debugPrint("📌 Add Favorite Place Response Data: $data");
        debugPrint("📌 ResponseCode: ${data["ResponseCode"]}");
        debugPrint("📌 Result: ${data["Result"]}");
        debugPrint("📌 Message: ${data["message"]}");

        if (data["Result"] == true || data["ResponseCode"] == 200) {
          isLoading = false;
          update();
          showAppToast(data["message"] ?? "Place saved successfully");
          return true;
        } else {
          String errorMsg = data["message"] ?? "Failed to save place";
          if (data["ResponseCode"] != null) {
            errorMsg =
                "${data["message"] ?? "Error"} (Code: ${data["ResponseCode"]})";
          }
          showAppToast(errorMsg);
          isLoading = false;
          update();
          return false;
        }
      } else {
        showAppToast("Server error: ${apiResponse.statusCode}");
        isLoading = false;
        update();
        return false;
      }
    } catch (e, s) {
      debugPrint("Error: $e");
      debugPrint("Stack: $s");
      showAppToast("⚠ Error: $e");
      isLoading = false;
      update();
      return false;
    }
  }

  /// POST to customer-location-store - add saved location
  /// Body: c_id, subtitle, drop_lon, drop_lat, drop_address, type, place_name (optional for 'other' type)
  /// Response: success, message, data { id, c_id, subtitle, drop_lon, drop_lat, drop_address }
  Future<bool> addCustomerLocationStore({
    required String cId,
    required String subtitle,
    required String dropLon,
    required String dropLat,
    required String dropAddress,
    String type = 'other',
    String? placeName,
  }) async {
    try {
      isLoading = true;
      update();

      final url = "${Config.baseurl}customer-location-store";
      final requestBody = {
        "c_id": cId.toString().trim(),
        "subtitle": subtitle.trim(),
        "drop_lon": dropLon.trim(),
        "drop_lat": dropLat.trim(),
        "drop_address": dropAddress.trim(),
        "type": type.trim(),
      };

      // Add place_name if provided (for 'other' type custom names)
      if (placeName != null && placeName.trim().isNotEmpty) {
        requestBody["place_name"] = placeName.trim();
      }

      final jsonBody = jsonEncode(requestBody);

      debugPrint("📌 Customer Location Store API URL: $url");
      debugPrint("📌 Request Body: $requestBody");

      final apiResponse = await ApiHandler.post(
        url,
        context: null,
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          "Accept": "application/json",
        },
        body: jsonBody,
        showErrorSnackbar: false,
      );

      debugPrint("📌 Customer Location Store Status: ${apiResponse.statusCode}");
      debugPrint("📌 Response: ${apiResponse.rawBody}");

      isLoading = false;
      update();

      if (apiResponse.success) {
        try {
          final data = apiResponse.data;
          final success =
              data["success"] == true || data["Result"] == true;
          final message = data["message"] ??
              (success ? "Place saved successfully" : "Failed to save place");
          showAppToast(message);
          return success;
        } catch (_) {
          showAppToast("Invalid response from server");
          return false;
        }
      }
      showAppToast("Server error: ${apiResponse.statusCode}");
      return false;
    } catch (e, s) {
      debugPrint("Error addCustomerLocationStore: $e");
      debugPrint("Stack: $s");
      showAppToast("Error: $e");
      isLoading = false;
      update();
      return false;
    }
  }
}
