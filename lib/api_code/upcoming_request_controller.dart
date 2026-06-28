import 'dart:convert';
import 'package:poolpal/common_code/common_button.dart' show showAppToast;
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/all_request_api_model.dart';

class UpcomingRequestController extends GetxController {
  var allRequestDataModelupcoming = Rxn<AllRequestDataModel>();
  var allParcelRequestDataModelupcoming = Rxn<AllRequestDataModel>();
  var isLoading = false.obs;

  bool _upcomingInFlight = false;
  DateTime? _lastFetchTime;

  Future upcomingRequestApi({
    required String uid,
    context,
  }) async {
    if (_upcomingInFlight) return;
    if (_lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!).inSeconds < 8 &&
        allRequestDataModelupcoming.value != null) {
      return;
    }
    _upcomingInFlight = true;
    isLoading.value = true;

    try {
      final body = {"uid": uid, "status": "upcoming", "booking_type": "taxi"};

      final response = await ApiHandler.post(
        "${Config.baseurl}${Config.allrequest}",
        context: null,
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json"
        },
        body: jsonEncode(body),
        showErrorSnackbar: false,
      );

      if (!response.success) {
        allRequestDataModelupcoming.value = null;
        if (response.statusCode >= 500) {
          showAppToast("Server error. Please try again later.");
        }
        return;
      }

      if (response.data == null) {
        allRequestDataModelupcoming.value = null;
        return;
      }

      final data = response.data;

      if (data["Result"] == true) {
        allRequestDataModelupcoming.value =
            allRequestDataModelFromJson(response.rawBody ?? '');
        _lastFetchTime = DateTime.now();
      } else {
        final msg = data["message"]?.toString();
        allRequestDataModelupcoming.value = null;
        if (msg != null &&
            msg.isNotEmpty &&
            !msg.toLowerCase().contains("no upcoming") &&
            !msg.toLowerCase().contains("no request") &&
            !msg.toLowerCase().contains("no data")) {
          showAppToast(msg);
        }
      }
    } finally {
      isLoading.value = false;
      _upcomingInFlight = false;
    }
  }

  Future forceRefresh({required String uid, context}) async {
    _lastFetchTime = null;
    allRequestDataModelupcoming.value = null;
    return upcomingRequestApi(uid: uid, context: context);
  }

  Future upcomingParcelRequestApi({
    required String uid,
    context,
  }) async {
    isLoading.value = true;

    final body = {"uid": uid, "status": "upcoming", "booking_type": "parcel"};

    final response = await ApiHandler.post(
      "${Config.baseurl}${Config.allrequest}",
      context: null,
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json"
      },
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (!response.success) {
      isLoading.value = false;
      allParcelRequestDataModelupcoming.value = null;
      if (response.statusCode >= 500) {
        showAppToast("Server error. Please try again later.");
      }
      return;
    }

    if (response.data == null) {
      isLoading.value = false;
      allParcelRequestDataModelupcoming.value = null;
      return;
    }

    final data = response.data;

    if (data["Result"] == true) {
      allParcelRequestDataModelupcoming.value =
          allRequestDataModelFromJson(response.rawBody ?? '');
      isLoading.value = false;
    } else {
      isLoading.value = false;
      final msg = data["message"]?.toString();
      allParcelRequestDataModelupcoming.value = null;
      if (msg != null &&
          msg.isNotEmpty &&
          !msg.toLowerCase().contains("no upcoming") &&
          !msg.toLowerCase().contains("no request")) {
        showAppToast(msg);
      }
    }
  }
}
