import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:poolpal/utills/api_handler.dart';

import '../api_model/faq_model.dart';
import '../common_code/config.dart';
import '../common_code/colore_screen.dart';

// class FaqApiController extends GetxController implements GetxService {
//   FaqApiiimodel? faqApiiimodel;
//   bool isLoading = true;
//
//   Future faqlistapi({
//     required String uid,
//   }) async {
//     Map body = {
//       "uid": uid,
//     };
//
//     Map<String, String> userHeader = {"Content-type": "application/json", "Accept": "application/json"};
//
//     var response = await http.post(Uri.parse(Config.baseurl + Config.faqapi), body: jsonEncode(body), headers: userHeader);
//
//     print(body);
//     print(response.body);
//
//     var data = jsonDecode(response.body);
//     if(response.statusCode == 200){
//       faqApiiimodel = faqApiiimodelFromJson(response.body);
//       if(data["Result"] == true){
//
//         isLoading = false;
//         update();
//         return jsonDecode(response.body);
//       }
//       else{
//       }
//     }
//     else{
//     }
//
//
//   }
// }




class FaqApiController extends GetxController implements GetxService {
  FaqApiiimodel? faqApiiimodel;
  bool isLoading = true;

  Future faqlistapi(context) async{

    Map<String,String> userHeader = {"Content-type": "application/json", "Accept": "application/json"};
    final apiResponse = await ApiHandler.get(
      Config.baseurl + Config.faqapi,
      context: context,
      headers: userHeader,
      showErrorSnackbar: false,
    );

    print("++++payment++++:-- ${apiResponse.rawBody}");

    if(apiResponse.success){
      final data = apiResponse.data;
      if(data["Result"] == true){
        faqApiiimodel = faqApiiimodelFromJson(apiResponse.rawBody!);
        isLoading = false;
        update();
      }
      else{
        Get.back();
        Fluttertoast.showToast(msg: "${data["message"]}");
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
