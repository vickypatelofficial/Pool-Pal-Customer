import 'dart:convert';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/wallet_api_model.dart';

class WalletReportApiController extends GetxController implements GetxService {
  WalletReportApiModel? walletReportApiModel;
  bool isLoading = true;

  Future walletreportApi({required String uid}) async {
    isLoading = true;
    update();

    final body = {"uid": uid};

    final response = await ApiHandler.post(
      Config.baseurl + Config.walletreportapi,
      context: null,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    isLoading = false;
    update();

    if (!response.success || response.data == null) {
      Fluttertoast.showToast(msg: "Something went wrong. Please try again.");
      return;
    }

    final data = response.data;

    if (data["Result"] == true) {
      walletReportApiModel = walletReportApiModelFromJson(response.rawBody ?? '');
      if (walletReportApiModel?.result == true) {
        update();
      } else {
        Fluttertoast.showToast(
          msg: walletReportApiModel?.message ?? "Something went wrong.",
        );
      }
    } else {
      Fluttertoast.showToast(
        msg: data["message"]?.toString() ??
            data["ResponseMsg"]?.toString() ??
            "Something went wrong.",
      );
    }
  }
}
