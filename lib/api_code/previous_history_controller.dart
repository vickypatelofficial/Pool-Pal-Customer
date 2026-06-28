import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:poolpal/api_model/previous_history_model.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/common_code/common_button.dart' show showAppToast;
import 'package:poolpal/utills/api_handler.dart';

class PreviousHistoryController extends GetxController {
  var isLoading = false.obs;
  var historyList = <PreviousHistoryModel>[].obs;

  Future<void> getPreviousHistory({required String uid}) async {
    try {
      isLoading(true);

      Map<String, String> userHeader = {
        "Content-type": "application/json",
        "Accept": "application/json"
      };

      final url = "${Config.baseurl}customer-locations/$uid";

      final apiResponse = await ApiHandler.get(
        url,
        context: null,
        headers: userHeader,
        showErrorSnackbar: false,
      );

      if (apiResponse.success) {
        final jsonData = apiResponse.data;

        var list = jsonData["data"] as List;
        print('.........Lentgh ${list.length}............');
        historyList.value =
            list.map((e) => PreviousHistoryModel.fromJson(e)).toList();
      }
    } catch (e, s) {
      print("Error: $e");
      print("Error: $s");
    } finally {
      isLoading(false);
    }
  }

  Future<bool> updateLocationType({
    required int locationId,
    required String newType,
    String? placeName,
  }) async {
    try {
      var url = Uri.parse("${Config.baseurl}customer-location-edit-type");

      Map<String, String> userHeader = {
        "Content-type": "application/json",
        "Accept": "application/json"
        // If authentication is needed, add "Authorization": "Bearer <token>" here
      };

      final Map<String, dynamic> bodyMap = {
        "id": locationId,
        "type": newType,
      };

      // Add place_name if provided (for 'other' type custom names)
      if (placeName != null && placeName.trim().isNotEmpty) {
        bodyMap["place_name"] = placeName.trim();
      }

      var body = json.encode(bodyMap);

      print('Sending PUT to: $url with body: $body');

      // http.put is not supported by ApiHandler — keeping direct http call
      final response = await http.put(
        url,
        headers: userHeader,
        body: body,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('Location type updated successfully: ${response.body}');

        return true;
      } else {
        print('Failed to update location type. Status: ${response.statusCode}');
        print('Response body: ${response.body}');
        return false;
      }
    } catch (e, s) {
      print("Error updating location type: $e");
      print("Stack trace: $s");
      return false;
    }
  }

  /// Delete a saved customer location by id.
  /// Tries: POST customer-location-delete with body { "id": locationId }
  Future<bool> deleteCustomerLocation({
    required int locationId,
    required String uid,
  }) async {
    try {
      final url = "${Config.baseurl}customer-location-delete";
      Map<String, String> headers = {
        "Content-Type": "application/json",
        "Accept": "application/json",
      };

      debugPrint("Delete location: $url id=$locationId");

      final apiResponse = await ApiHandler.post(
        url,
        context: null,
        headers: headers,
        body: json.encode({"id": locationId}),
        showErrorSnackbar: false,
      );

      debugPrint("Delete location status: ${apiResponse.statusCode}");
      debugPrint("Delete location response: ${apiResponse.rawBody}");

      if (apiResponse.success) {
        try {
          final data = apiResponse.data;
          final success = data["success"] == true ||
              data["Result"] == true ||
              data["result"] == true;
          final message = data["message"]?.toString() ??
              data["Message"]?.toString() ??
              (success
                  ? "Place deleted successfully"
                  : "Could not delete place. Try again.");
          if (success) {
            showAppToast(message);
            await getPreviousHistory(uid: uid);
            return true;
          }
          showAppToast(message);
          return false;
        } catch (_) {
          showAppToast("Could not delete place. Try again.");
          return false;
        }
      }
      showAppToast("Could not delete place. Try again.");
      return false;
    } catch (e, s) {
      debugPrint("Error deleteCustomerLocation: $e");
      debugPrint("Stack: $s");
      showAppToast("Could not delete place. Try again.");
      return false;
    }
  }
}
