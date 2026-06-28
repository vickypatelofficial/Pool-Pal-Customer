import 'dart:convert';
import 'package:get/get.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/api_handler.dart';
import '../api_model/chat_list_model.dart';
import '../api_model/support_ticket_model.dart';
import '../api_model/support_message_model.dart';

/// Admin/support receiver ID — always "1"
const String kSupportReceiverId = "1";

class SupportChatController extends GetxController implements GetxService {
  ChatListApiModel? chatHistory;
  bool isLoading = false;

  // Ticket-based support
  List<SupportTicket> tickets = [];
  List<SupportMessage> messages = [];
  bool isTicketsLoading = false;
  bool isMessagesLoading = false;
  bool isSending = false;

  // Support contact info
  Map<String, dynamic>? supportContact;

  /// Returns true if there are existing messages with support
  bool get hasPreviousChat =>
      chatHistory?.chatList != null && chatHistory!.chatList!.isNotEmpty;

  /// Returns true if there are open tickets
  bool get hasOpenTickets =>
      tickets.any((t) => t.status == 'open' || t.status == 'in_progress');

  /// Last message text for preview
  String get lastMessagePreview {
    if (!hasPreviousChat) return '';
    final lists = chatHistory!.chatList!;
    for (int i = lists.length - 1; i >= 0; i--) {
      final chats = lists[i].chat;
      if (chats != null && chats.isNotEmpty) {
        return chats.last.message ?? '';
      }
    }
    return '';
  }

  Future<void> fetchSupportChatHistory({required String uid}) async {
    isLoading = true;
    update();

    final body = {
      "uid": uid,
      "sender_id": uid,
      "recevier_id": kSupportReceiverId,
      "status": "customer",
    };

    final response = await ApiHandler.post(
      Config.chaturl + Config.chatlist,
      context: null,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (response.success && response.data?["Result"] == true) {
      chatHistory = chatListApiModelFromJson(response.rawBody!);
    } else {
      chatHistory = null;
    }

    isLoading = false;
    update();
  }

  // ── Ticket-based support methods ──────────────────────────────────

  Future<Map<String, dynamic>?> createTicket({
    required String uid,
    required String supportType,
    required String subject,
    String? initialMessage,
  }) async {
    isLoading = true;
    update();

    final body = {
      "uid": uid,
      "support_type": supportType,
      "subject": subject,
      if (initialMessage != null) "initial_message": initialMessage,
    };

    final response = await ApiHandler.post(
      Config.supportUrl + Config.createTicket,
      context: null,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    isLoading = false;
    update();

    if (response.success && response.data?['Result'] == true) {
      return response.data;
    }
    return null;
  }

  Future<void> fetchMyTickets({required String uid}) async {
    isTicketsLoading = true;
    update();

    final body = {"uid": uid};

    final response = await ApiHandler.post(
      Config.supportUrl + Config.myTickets,
      context: null,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (response.success && response.data?['Result'] == true) {
      final List<dynamic> ticketsJson = response.data['tickets'] ?? [];
      tickets = ticketsJson.map((j) => SupportTicket.fromJson(j)).toList();
    } else {
      tickets = [];
    }

    isTicketsLoading = false;
    update();
  }

  Future<void> fetchMessages({required String uid, required String ticketId}) async {
    isMessagesLoading = true;
    update();

    final body = {"uid": uid, "ticket_id": ticketId};

    final response = await ApiHandler.post(
      Config.supportUrl + Config.getMessages,
      context: null,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (response.success && response.data?['Result'] == true) {
      final List<dynamic> messagesJson = response.data['messages'] ?? [];
      messages = messagesJson.map((j) => SupportMessage.fromJson(j)).toList();
    } else {
      messages = [];
    }

    isMessagesLoading = false;
    update();
  }

  Future<bool> sendMessage({
    required String uid,
    required String ticketId,
    required String message,
  }) async {
    isSending = true;
    update();

    final body = {
      "uid": uid,
      "ticket_id": ticketId,
      "message": message,
    };

    final response = await ApiHandler.post(
      Config.supportUrl + Config.sendMessage,
      context: null,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    isSending = false;
    update();

    return response.success && response.data?['Result'] == true;
  }

  Future<bool> closeTicket({
    required String uid,
    required String ticketId,
    int? rating,
    String? feedback,
  }) async {
    final body = {
      "uid": uid,
      "ticket_id": ticketId,
      if (rating != null) "rating": rating,
      if (feedback != null) "feedback": feedback,
    };

    final response = await ApiHandler.post(
      Config.supportUrl + Config.closeTicket,
      context: null,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    return response.success && response.data?['Result'] == true;
  }

  Future<void> fetchContactInfo({required String uid}) async {
    final body = {"uid": uid};

    final response = await ApiHandler.post(
      Config.supportUrl + Config.contactInfo,
      context: null,
      headers: {"Content-type": "application/json", "Accept": "application/json"},
      body: jsonEncode(body),
      showErrorSnackbar: false,
    );

    if (response.success && response.data?['Result'] == true) {
      supportContact = response.data['support_contact'];
    }
    update();
  }
}
