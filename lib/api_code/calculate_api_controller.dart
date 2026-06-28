import 'dart:convert';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/calculate_api_model.dart';

class CalculateController extends GetxController implements GetxService {
  CalCulateModel? calCulateModel;

  Future calculateApi(
      {context,
      required String uid,
      required String mid,
      required String mrole,
      required String pickup_lat_lon,
      required String drop_lat_lon,
      required List drop_lat_lon_list}) async {
    final body = {
      "uid": uid,
      "mid": mid,
      "mrole": mrole,
      "pickup_lat_lon": pickup_lat_lon,
      "drop_lat_lon": drop_lat_lon,
      "drop_lat_lon_list": drop_lat_lon_list,
    };

    print('+ + + + + CalCulate + + + + + + :--- $body');

    final response = await ApiHandler.post(
      Config.baseurl + Config.calculate,
      context: context,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (!response.success || response.data == null) {
      return {"Result": false, "message": response.message};
    }

    final data = response.data;
    print('- - - - - CalCulate - - - - - - :--- $data');

    if (data["Result"] == true) {
      calCulateModel = calCulateModelFromJson(response.rawBody ?? '');
    }
    return data;
  }
}

void showToastForDuration(String message, int durationInSeconds) {
  final msg = message.trim();
  if (msg.isEmpty || msg == 'null') return;
  Fluttertoast.showToast(
    msg: msg,
    backgroundColor: toastSnackbarBackgroundColor,
    textColor: toastSnackbarTextColor,
    fontSize: 16,
    toastLength: Toast.LENGTH_SHORT,
    gravity: ToastGravity.BOTTOM,
  );
}
