import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/cancel_reason_api_model.dart';

class CancelRasonRequestApiController extends GetxController
    implements GetxService {
  CancelReasonModel? cancelReasonModel;
  bool isLoading = true;

  cancelreasonApi(context, {String? requestId}) async {
    isLoading = true;
    update();
    final url = (requestId != null && requestId.isNotEmpty)
        ? '${Config.baseurl}${Config.vehicalcancelreason}?request_id=$requestId'
        : Config.baseurl + Config.vehicalcancelreason;
    final response = await ApiHandler.get(
      url,
      context: context,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      showErrorSnackbar: true,
    );

    if (!response.success || response.data == null) return;

    final data = response.data;

    if (data["Result"] == true) {
      cancelReasonModel = cancelReasonModelFromJson(response.rawBody ?? '');
      isLoading = false;
      update();
    }
  }
}
