import 'dart:async';
import 'dart:convert';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:flutter/material.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/all_request_api_model.dart';

class ParcelAllRequestDataApiController extends GetxController
    implements GetxService {
  AllRequestDataModel? allRequestDataModelupcoming;
  AllRequestDataModel? allRequestDataModelcompleted;
  AllRequestDataModel? allRequestDataModelcancelled;
  bool isLoading = true;

  Future allrequestApi({
    context,
    required String uid,
    required String status,
  }) async {
    try {
      Map body = {"uid": uid, "status": status, "booking_type": "parcel"};

      Map<String, String> userHeader = {
        "Content-type": "application/json",
        "Accept": "application/json",
      };

      print('+ + + + + Parcel All request + + + + + + :--- $body');

      final apiResponse = await ApiHandler.post(
        Config.baseurl + Config.allparcelrequest,
        context: context,
        headers: userHeader,
        body: jsonEncode(body),
        showErrorSnackbar: false,
      );

      print('- - - - - Parcel All request - - - - - - :--- ${apiResponse.rawBody}');

      if (apiResponse.success) {
        final data = apiResponse.data;
        if (data["Result"] == true) {
          if (status == "upcoming") {
            print("+++++ upcoming +++++");
            allRequestDataModelupcoming =
                allRequestDataModelFromJson(apiResponse.rawBody!);
          } else if (status == "completed") {
            print("+++++ completed +++++");
            allRequestDataModelcompleted =
                allRequestDataModelFromJson(apiResponse.rawBody!);
          } else {
            print("+++++ cancelled +++++");
            allRequestDataModelcancelled =
                allRequestDataModelFromJson(apiResponse.rawBody!);
          }

          update();

          if (allRequestDataModelupcoming?.result == true) {
            isLoading = false;
            update();
          } else {
            // Fluttertoast.showToast(
            //   msg: "${allRequestDataModelupcoming?.message ?? 'No data found'}",
            // );
          }
        } else {
          showToastForDuration("${data["message"]}", 2);
        }
      } else {
        showToastForDuration("Something went wrong!.....", 2);
      }
    } catch (e) {
      print("Error in allrequestApi: $e");
      showToastForDuration("Unexpected error occurred. Please try again.", 2);
    }
  }

  void showToastForDuration(String msg, int seconds) {
    Fluttertoast.showToast(
      msg: msg,
      backgroundColor: toastSnackbarBackgroundColor,
      textColor: toastSnackbarTextColor,
      timeInSecForIosWeb: seconds,
      toastLength: Toast.LENGTH_SHORT,
    );
  }
}
