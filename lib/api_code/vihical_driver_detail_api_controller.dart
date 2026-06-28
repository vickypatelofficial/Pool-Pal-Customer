import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/vihical_driver_detail_api_model.dart';
import 'calculate_api_controller.dart';

class VihicalDriverDetailApiController extends GetxController
    implements GetxService {
  RxBool isLoading = false.obs;
  VihicalDriverDetailModel? vihicalDriverDetailModel;

  Future<dynamic> vihicaldriverdetailapi({
    context,
    required String uid,
    required String d_id,
    required String request_id,
    String? shareCode,
  }) async {
    if (uid.isEmpty || uid == 'null') {
      return {"Result": false, "message": "User not logged in"};
    }
    if (d_id.isEmpty || request_id.isEmpty) {
      return {"Result": false, "message": "Missing ride identifiers"};
    }
    isLoading.value = true;
    update();

    final body = <String, String>{
      "uid": uid,
      "d_id": d_id,
      "request_id": request_id,
      if (shareCode != null && shareCode.isNotEmpty) "share_code": shareCode,
    };

    final response = await ApiHandler.post(
      Config.baseurl + Config.vihicaldriverdetail,
      context: context,
      headers: {"Content-Type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    isLoading.value = false;
    update();

    if (!response.success || response.data == null) {
      showToastForDuration("Something went wrong. Please try again.", 2);
      return {"Result": false, "message": response.message};
    }

    final data = response.data;

    if (data["Result"] == true) {
      vihicalDriverDetailModel = vihicalDriverDetailModelFromJson(response.rawBody ?? '');
    }
    return data;
  }

  /// Fetch ride details using only a share code (for deep link tracking).
  Future<dynamic> fetchByShareCode({required String shareCode}) async {
    isLoading.value = true;
    update();

    final body = {"share_code": shareCode};

    final response = await ApiHandler.post(
      Config.baseurl + Config.vihicaldriverdetail,
      context: null,
      headers: {"Content-Type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    isLoading.value = false;
    update();

    if (!response.success || response.data == null) {
      return {"Result": false, "message": response.message};
    }

    final data = response.data;

    if (data["Result"] == true) {
      vihicalDriverDetailModel = vihicalDriverDetailModelFromJson(response.rawBody ?? '');
    }
    return data;
  }
}
