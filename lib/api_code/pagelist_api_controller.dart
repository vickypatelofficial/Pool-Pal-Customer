import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/pagelist_api_model.dart';
import '../common_code/config.dart';
import '../common_code/colore_screen.dart';


class pagelistApiController extends GetxController implements GetxService {

  PageListApiiimodel? pageListApiiimodel;
  bool isLoading = true;

  pagelistttApi(context) async{

    Map<String,String> userHeader = {"Content-type": "application/json", "Accept": "application/json"};
    final apiResponse = await ApiHandler.get(
      Config.baseurl + Config.pagelistapi,
      context: context,
      headers: userHeader,
      showErrorSnackbar: false,
    );

    print(apiResponse.rawBody);

    if(apiResponse.success){
      final data = apiResponse.data;
      if(data["Result"] == true){
        pageListApiiimodel = pageListApiiimodelFromJson(apiResponse.rawBody!);
        isLoading = false;
        update();
      }
      else{
        Get.back();
        Fluttertoast.showToast(msg: "${data["Result"]}");
      }
    }
    else{
      Get.back();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Something went Wrong....!!!",
              style: TextStyle(color: toastSnackbarTextColor)),
          backgroundColor: toastSnackbarBackgroundColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }
}
