import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/home_wallete_api_model.dart';

class HomeWalletApiController extends GetxController implements GetxService {
  HomeWalleteApiModel? homeWalleteApiModel;
  bool isLoading = true;

  Future homwwalleteApi({context, required String uid}) async {
    final body = {"uid": uid};

    print('+ + + + + HomeWalletApiController + + + + + + :--- $body');

    final response = await ApiHandler.post(
      Config.baseurl + Config.homewallte,
      context: context,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    isLoading = false;
    update();

    if (!response.success || response.data == null) {
      return null;
    }

    final data = response.data;
    print('- - - - - HomeWalletApiController - - - - - - :--- $data');

    if (data["Result"] == true) {
      homeWalleteApiModel = homeWalleteApiModelFromJson(response.rawBody ?? '');
    }
    return data;
  }
}
