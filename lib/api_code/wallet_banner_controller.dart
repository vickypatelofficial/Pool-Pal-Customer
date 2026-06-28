import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/wallet_banner_model.dart';

class WalletBannerController extends GetxController implements GetxService {
  WalletBannersApiModel? walletBannersApiModel;
  bool isLoading = false;

  List<WalletBanner> get banners =>
      walletBannersApiModel?.banners
          ?.where((b) => b.isActive == true)
          .toList() ??
      [];

  Future<void> fetchBanners() async {
    isLoading = true;
    update();

    final response = await ApiHandler.get(
      Config.baseurl + Config.walletBannersApi,
      context: null,
      headers: {
        "Content-type": "application/json",
        "Accept": "application/json"
      },
      showErrorSnackbar: false,
    );

    isLoading = false;

    if (!response.success || response.data == null) {
      update();
      return;
    }

    final data = response.data;
    if (data["Result"] == true) {
      walletBannersApiModel =
          walletBannersApiModelFromJson(response.rawBody ?? '');
    }

    update();
  }
}
