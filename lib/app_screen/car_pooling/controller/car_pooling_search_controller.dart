import 'package:get/get.dart';

class CarPoolingSearchController extends GetxController {
  var selectedDate = DateTime.now().obs;

  void updateDate(DateTime date) {
    selectedDate.value = date;
  }
}
