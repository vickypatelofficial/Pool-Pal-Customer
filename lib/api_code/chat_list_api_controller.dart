import 'dart:async';
import 'dart:convert';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/chat_list_model.dart';
import '../api_model/home_map_api_model.dart';
import 'calculate_api_controller.dart';


class ChatListApiController extends GetxController implements GetxService {
  ChatListApiModel? chatListApiModel;
  bool isLoading = true;

  /// Add message optimistically so it appears immediately in the UI
  void addMessageOptimistically(String messageText) {
    if (chatListApiModel == null || chatListApiModel!.chatList == null) return;
    final now = DateTime.now();
    final h = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    final timeStr =
        '$h:${now.minute.toString().padLeft(2, '0')} ${now.hour >= 12 ? 'PM' : 'AM'}';
    final dateStr =
        '${_weekdays[now.weekday - 1]}, ${_months[now.month - 1]} ${now.day}, ${now.year}';
    final newChat = Chat(
      id: -1,
      date: timeStr,
      message: messageText,
      status: 1,
    );
    final chatList = chatListApiModel!.chatList!;
    if (chatList.isNotEmpty && chatList.last.date == dateStr) {
      chatList.last.chat ??= [];
      chatList.last.chat!.add(newChat);
    } else {
      chatList.add(ChatList(date: dateStr, chat: [newChat]));
    }
    update();
  }

  static const _weekdays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  Future chatlistApi({context,required String uid,required String sender_id,required String recevier_id,required String status, bool background = false}) async {
    if (!background) {
      isLoading = true;
      update();
    }
    Map body = {
      "uid" : uid,
      "sender_id": sender_id,
      "recevier_id": recevier_id,
      "status": status,
    };

    Map<String, String> userHeader = {
      "Content-type": "application/json",
      "Accept": "application/json"
    };

    final apiResponse = await ApiHandler.post(
      Config.chaturl + Config.chatlist,
      context: context,
      headers: userHeader,
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    print('+ + + + + chatlistApi + + + + + + :--- $body');
    print('- - - - - chatlistApi t - - - - - - :--- ${apiResponse.rawBody}');

    if (apiResponse.success) {
      final data = apiResponse.data;
      if (data["Result"] == true) {

        chatListApiModel = chatListApiModelFromJson(apiResponse.rawBody!);
        if (chatListApiModel!.result == true) {
          // Get.offAll(BoardingPage());
          isLoading = false;
          update();

          // showToastForDuration("${data["message"]}", 3);

          return data;

        } else {

          // showToastForDuration("${data["message"]}", 3);

          return data;
        }

      } else {

        // showToastForDuration("${data["message"]}", 3);

        return data;
      }

    } else {

      showToastForDuration("Somthing went wrong!.....", 3);


    }
  }
}
