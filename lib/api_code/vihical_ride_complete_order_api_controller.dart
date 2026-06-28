import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:http/http.dart' as http;
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/vihical_ride_api_model.dart';
import '../common_code/config.dart';

String ridecompleterequestid = "";

class VihicalRideCompleteOrderApiController extends GetxController
    implements GetxService {
  VihicalRideCompleteApiModel? vihicalRideCompleteApiModel;
  bool orederloader = false;
  bool isloadoing = false;

  Future vihicalridecomplete(
      {required String payment_id,
      required String payment_img,
      required String uid,
      required String d_id,
      required String request_id,
      required String wallet,
      context}) async {
    print("vvvpayment_imgvvv:-- ${payment_img}");

    if (orederloader) {
      return;
    } else {
      orederloader = true;
    }

    var request = http.MultipartRequest(
        'POST', Uri.parse(Config.baseurl + Config.vihicalridecomplete));

    request.fields.addAll({
      'uid': uid,
      'd_id': d_id,
      'request_id': request_id,
      'wallet': wallet,
      'payment_id': payment_id,
    });

    if (payment_img != "") {
      request.files
          .add(await http.MultipartFile.fromPath('payment_img', payment_img));
    } else {
      print("ffffffffffff");
    }

    http.StreamedResponse response = await request.send();

    final responseString = await response.stream.bytesToString();
    final responsnessaj = jsonDecode(responseString);

    if (response.statusCode == 200) {
      orederloader = false;

      print("MMMMMMMMM (bar) MMMMMMMMM:- ${responsnessaj["review_list"]}");

      if (responsnessaj["Result"] == true) {
        isloadoing = false;
        ridecompleterequestid = responsnessaj["request_id"].toString();
        vihicalRideCompleteApiModel =
            VihicalRideCompleteApiModel.fromJson(responsnessaj);
        _resetRideData();
        Fluttertoast.showToast(msg: responsnessaj["message"]);
      } else {
        Fluttertoast.showToast(msg: responsnessaj["message"]);
      }
    } else {
      Fluttertoast.showToast(msg: responsnessaj["message"]);
    }
  }

  Future payOnlineRideCompletePayment({
    required String payment_id,
    required String payment_img,
    required String uid,
    required String transaction_id,
    required String request_id,
    required String razorpayOrderId,
    required String razorpay_signature,
    required String payment_method,
    required BuildContext context,
  }) async {
    if (orederloader) return;
    orederloader = true;

    final body = {
      "uid": uid,
      "order_id": request_id,
      "payment_id": payment_id,
      "razorpay_payment_id": transaction_id,
      "razorpay_order_id": razorpayOrderId,
      "razorpay_signature": razorpay_signature,
      "payment_status": "success",
      "payment_method": payment_method,
    };

    final response = await ApiHandler.post(
      Config.baseurl + Config.onlineridecompletepayment,
      context: context,
      headers: {"Content-Type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    orederloader = false;

    if (!response.success || response.data == null) {
      Fluttertoast.showToast(msg: "Something went wrong!");
      return;
    }

    final data = response.data;

    if (data["Result"] == true) {
      _resetRideData();
      Fluttertoast.showToast(msg: data["message"]);
    } else {
      Fluttertoast.showToast(msg: data["message"]);
    }
  }

  void _resetRideData() {
    pickupcontroller.text = "";
    dropcontroller.text = "";
    latitudepick = 0.0;
    longitudepick = 0.0;
    latitudedrop = 0.0;
    longitudedrop = 0.0;
    picktitle = "";
    picksubtitle = "";
    droptitle = "";
    dropsubtitle = "";
    droptitlelist = [];
    destinationlat = [];
    destinationlong = [];
    textfieldlist = [];
  }

  Future parcelvehicalridecomplete(
      {required String payment_id,
      required String payment_img,
      required String uid,
      required String d_id,
      required String request_id,
      required String wallet,
      context}) async {
    print("vvvpayment_imgvvv:-- ${payment_img}");
    print('..............parcel complete api calling ............');

    var request = http.MultipartRequest(
        'POST', Uri.parse(Config.baseurl + Config.parcelvehicalridecomplete));

    request.fields.addAll({
      'uid': uid,
      'd_id': d_id,
      'request_id': request_id,
      'wallet': wallet,
      'payment_id': payment_id,
      'actual_weight': '100Kg',
      'parcel_condition': 'Good',
      "condition_notes": 'Nice',
    });

    if (payment_img != "") {
      request.files
          .add(await http.MultipartFile.fromPath('payment_img', payment_img));
    } else {
      print("ffffffffffff");
    }

    http.StreamedResponse response = await request.send();

    print("Request fields: ${request.fields}");
    final responseString = await response.stream.bytesToString();
    final responsnessaj = jsonDecode(responseString);

    if (response.statusCode == 200) {
      orederloader = false;

      print("MMMMMMMMM (bar) MMMMMMMMM:- ${responsnessaj["review_list"]}");

      if (responsnessaj["Result"] == true) {
        isloadoing = false;
        ridecompleterequestid = responsnessaj["request_id"].toString();
        vihicalRideCompleteApiModel =
            VihicalRideCompleteApiModel.fromJson(responsnessaj);
        _resetRideData();
        Fluttertoast.showToast(msg: responsnessaj["message"]);
      } else {
        Fluttertoast.showToast(msg: responsnessaj["message"]);
      }
    } else {
      Fluttertoast.showToast(msg: responsnessaj["message"]);
    }
  }

  Future<void> searchLocation(
      {required int uid,
      required String dropLat,
      required String dropLon,
      required String title,
      required String subTitle}) async {
    final requestBody = {
      "c_id": uid,
      "drop1_lat": dropLat,
      "drop1_lon": dropLon,
      'title': title,
      'sub_title': subTitle,
    };

    final response = await ApiHandler.post(
      '${Config.imageurl}/details/search_location',
      context: null,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(requestBody),
      showErrorSnackbar: false,
    );

    if (response.success && response.data != null) {
      print('Success: ${response.data}');
    } else {
      print('Error: ${response.statusCode}');
    }
  }
}
