import 'dart:convert';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/account_delete_api_model.dart';


class DeleteAccount extends GetxController implements GetxService {
  AccountDeleteApiModel? deleteApiModel;
  bool isLoading = true;


  Future deleteaccountApi({required String id}) async {
    Map body = {
      "id": id,
    };

    Map<String, String> userHeader = {
      "Content-type": "application/json",
      "Accept": "application/json"
    };

    print('+ + + + + Delete + + + + + + $body');

    final apiResponse = await ApiHandler.post(
      Config.baseurl + Config.delteuseraccount,
      context: null,
      headers: userHeader,
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    print('- - - - - Delete Account - - - - - - ${apiResponse.rawBody}');

    if (apiResponse.success) {
      final data = apiResponse.data;
      if (data["Result"] == true) {
        deleteApiModel = accountDeleteApiModelFromJson(apiResponse.rawBody!);
        if (deleteApiModel!.result == true) {
          isLoading = false;
          Fluttertoast.showToast(
            msg: "${deleteApiModel!.message}",
          );
          update();
          return data;
        } else {
          Fluttertoast.showToast(
            msg: "${deleteApiModel!.message}",
          );
        }
      } else {
        Fluttertoast.showToast(
          msg: "${data["message"]}",
        );
      }
    } else {
      Fluttertoast.showToast(
        msg: "Somthing went wrong!.....",
      );
    }
  }
}
