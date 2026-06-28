import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/review_data_api_model.dart';


class ReviewDataApiController extends GetxController implements GetxService {

  ReviewDataApiModel? reviewDataApiModel;
  bool isLoading = true;

  Future reviewdataApi() async{

    Map<String,String> userHeader = {"Content-type": "application/json", "Accept": "application/json"};
    final apiResponse = await ApiHandler.get(
      Config.baseurl + Config.reviewdata,
      context: null,
      headers: userHeader,
      showErrorSnackbar: false,
    );

    print("++++payment++++:-- ${apiResponse.rawBody}");

    if(apiResponse.success){
      final data = apiResponse.data;
      if(data["Result"] == true){
        reviewDataApiModel = reviewDataApiModelFromJson(apiResponse.rawBody!);
        isLoading = false;
        update();
        return data;
      }
      else{
        Get.back();
        Fluttertoast.showToast(msg: "${data["message"]}");
      }
    }
    else{
      Get.back();
      // ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Something went Wrong....!!!")));
    }
  }
}
