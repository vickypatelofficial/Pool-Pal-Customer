import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';

import '../api_model/mobile_check_api_model.dart';
import '../common_code/common_button.dart';

class MobilCheckController extends GetxController implements GetxService {
  MobilcheckModel? mobilecheckModel;

  Future MobileCheckApi({context, required String phone, required String ccode}) async {
    Map body = {
      "phone": phone,
      "ccode": ccode
    };

    Map<String, String> userHeader = {
      "Content-type": "application/json",
      "Accept": "application/json"
    };

    final response = await ApiHandler.post(
      Config.baseurl + Config.mobilecheck,
      context: context,
      headers: userHeader,
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    print('0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 - - - - - - - $body');
    print('1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 + + + + + + + ${response.rawBody}');

    if (!response.success || response.data == null) {
      snackbar(context: context, text: "Something went Wrong....!!!");
      return;
    }

    mobilecheckModel = mobilcheckModelFromJson(response.rawBody ?? '');
    return response.data;
  }
}
