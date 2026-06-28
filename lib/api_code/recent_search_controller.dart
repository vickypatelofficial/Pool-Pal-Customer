import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolpal/api_model/recent_search_model.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';

class RecentSearchController extends GetxController {
  var isLoading = false.obs;
  var recentSearchList = <RecentSearch>[].obs;

  Future<void> getRecentDropSearch({required String uid}) async {
    try {
      isLoading(true);

      Map<String, String> headers = {
        "Content-Type": "application/json",
        "Accept": "application/json",
      };

      final url = "${Config.baseurl}get_recent_drop_search";
      final body = json.encode({"uid": uid});

      debugPrint("📌 Recent Search API URL: $url");
      debugPrint("📌 Recent Search Request Body: $body");

      final apiResponse = await ApiHandler.post(
        url,
        context: null,
        headers: headers,
        body: body,
        showErrorSnackbar: false,
      );

      debugPrint("📌 Recent Search API Status Code: ${apiResponse.statusCode}");
      debugPrint("📌 Recent Search API Response: ${apiResponse.rawBody}");

      if (apiResponse.success) {
        final jsonData = apiResponse.data;
        final model = RecentSearchModel.fromJson(jsonData);

        if (model.result == true && model.recentSearches != null) {
          recentSearchList.value = model.recentSearches!;
          debugPrint("📌 Recent Search List Length: ${recentSearchList.length}");
        } else {
          recentSearchList.clear();
        }
      }
    } catch (e, s) {
      debugPrint("Error getRecentDropSearch: $e");
      debugPrint("Stack: $s");
    } finally {
      isLoading(false);
    }
  }
}
