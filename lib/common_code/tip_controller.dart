import 'package:get/get.dart';

class TipController extends GetxController {
  RxInt selectedTip = 0.obs;

  void selectTip(int amount) {
    selectedTip.value = amount;
  }
}
