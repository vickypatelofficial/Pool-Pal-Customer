import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/all_request_api_model.dart';

class AllRequestDataApiController extends GetxController
    implements GetxService {
  // Past bookings (completed + cancelled) loaded via status:"all" paginated
  List<ReuqestList> pastRides = [];
  bool isLoading = false;
  bool hasMore = true;
  int? _lastId;
  String? _lastTime;

  // Kept for backward compat with upcoming ride card in activity_screen
  AllRequestDataModel? allRequestDataModelupcoming;
  // Legacy — no longer used for past bookings display
  AllRequestDataModel? allRequestDataModelcompleted;
  AllRequestDataModel? allRequestDataModelcancelled;

  /// Fetch first page — call this on screen init / pull-to-refresh
  Future<void> fetchPastRides({required String uid}) async {
    if (isLoading) return;
    isLoading = true;
    hasMore = true;
    _lastId = null;
    _lastTime = null;
    pastRides = [];
    update();
    await _loadPage(uid: uid);
  }

  /// Fetch next page — call this when user scrolls to bottom
  Future<void> fetchMorePastRides({required String uid}) async {
    if (isLoading || !hasMore) return;
    await _loadPage(uid: uid);
  }

  Future<void> _loadPage({required String uid}) async {
    isLoading = true;
    update();

    final body = <String, dynamic>{
      "uid": uid,
      "status": "all",
      "booking_type": "taxi",
      "limit": 15,
      "sort_by": "time",
      "sort_order": "desc",
      if (_lastId != null) "last_id": _lastId,
      if (_lastTime != null) "last_time": _lastTime,
    };

    final apiResponse = await ApiHandler.post(
      Config.baseurl + Config.allrequest,
      context: null,
      headers: {
        "Content-type": "application/json",
        "Accept": "application/json",
      },
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (apiResponse.success) {
      final data = apiResponse.data;
      if (data["Result"] == true) {
        final newRides = (data["Reuqest_list"] as List? ?? [])
            .map((x) => ReuqestList.fromJson(x))
            .toList();
        pastRides.addAll(newRides);

        final pagination = data["pagination"];
        hasMore = pagination?["has_more"] == true;
        _lastId = pagination?["last_id"];
        _lastTime = pagination?["last_time"]?.toString();
      } else {
        hasMore = false;
      }
    } else {
      hasMore = false;
    }

    isLoading = false;
    WidgetsBinding.instance.addPostFrameCallback((_) => update());
  }

  /// Fetch only the most recent 5 rides — used by SupportScreen
  List<ReuqestList> recentRides = [];
  bool recentRidesLoading = false;

  Future<void> fetchRecentRides({required String uid}) async {
    if (recentRidesLoading) return;
    recentRidesLoading = true;
    update();

    final body = {
      "uid": uid,
      "status": "all",
      "booking_type": "taxi",
      "limit": 5,
    };

    final apiResponse = await ApiHandler.post(
      Config.baseurl + Config.allrequest,
      context: null,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (apiResponse.success && apiResponse.data?["Result"] == true) {
      recentRides = (apiResponse.data["Reuqest_list"] as List? ?? [])
          .map((x) => ReuqestList.fromJson(x))
          .toList();
    } else {
      recentRides = [];
    }

    recentRidesLoading = false;
    WidgetsBinding.instance.addPostFrameCallback((_) => update());
  }

  /// Legacy: still used by activity_screen for the upcoming ride card
  Future<void> allrequestApi(
      {context, required String uid, required String status}) async {
    final body = {"uid": uid, "status": status, "booking_type": "taxi"};
    final apiResponse = await ApiHandler.post(
      Config.baseurl + Config.allrequest,
      context: context,
      headers: {
        "Content-type": "application/json",
        "Accept": "application/json",
      },
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (apiResponse.success) {
      final data = apiResponse.data;
      final model = data["Result"] == true
          ? allRequestDataModelFromJson(apiResponse.rawBody!)
          : null;
      if (status == "upcoming") {
        allRequestDataModelupcoming = model;
      } else if (status == "completed") {
        allRequestDataModelcompleted = model;
      } else if (status == "cancelled") {
        allRequestDataModelcancelled = model;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => update());
    }
  }
}
