import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolpal/api_code/support_chat_controller.dart';
import 'package:poolpal/api_model/support_message_model.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:poolpal/utills/socket_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SupportChatScreen extends StatefulWidget {
  final String ticketId;
  final String? subject;

  const SupportChatScreen({
    super.key,
    required this.ticketId,
    this.subject,
  });

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SocketService _socketService = SocketService();
  late final SupportChatController _chatCtrl;

  String? _userId;
  bool _initialLoading = true;

  @override
  void initState() {
    super.initState();
    _chatCtrl = Get.isRegistered<SupportChatController>()
        ? Get.find<SupportChatController>()
        : Get.put(SupportChatController());
    _initialize();
  }

  Future<void> _initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('userLogin');
    if (uid == null) return;
    final decoded = jsonDecode(uid);
    _userId = decoded['id']?.toString();
    if (_userId == null) return;

    await _chatCtrl.fetchMessages(uid: _userId!, ticketId: widget.ticketId);
    setState(() => _initialLoading = false);
    _scrollToBottom();
    _setupSocket();
  }

  void _setupSocket() {
    _socketService.connect();
    _socketService.joinTicket(widget.ticketId, _userId ?? '');

    _socketService.onNewMessage((data) {
      if (data['ticket_id'] == widget.ticketId) {
        final message = SupportMessage(
          id: 0,
          ticketId: data['ticket_id'] ?? '',
          senderType: data['sender_type'] ?? 'admin',
          senderId: data['sender_id']?.toString() ?? '',
          senderName: data['sender_name'] ?? 'Support',
          message: data['message'] ?? '',
          isRead: false,
          createdAt: DateTime.tryParse(data['created_at'] ?? '') ?? DateTime.now(),
        );

        setState(() {
          _chatCtrl.messages.add(message);
        });
        _scrollToBottom();
      }
    });

    _socketService.onTicketStatusUpdate((data) {
      if (data['ticket_id'] == widget.ticketId && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ticket status: ${data['status']}'),
            backgroundColor: theamcolor,
          ),
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _userId == null) return;

    _messageController.clear();

    // Optimistic local add
    final localMsg = SupportMessage(
      id: DateTime.now().millisecondsSinceEpoch,
      ticketId: widget.ticketId,
      senderType: 'customer',
      senderId: _userId!,
      senderName: 'You',
      message: text,
      isRead: false,
      createdAt: DateTime.now(),
    );
    setState(() {
      _chatCtrl.messages.add(localMsg);
    });
    _scrollToBottom();

    final success = await _chatCtrl.sendMessage(
      uid: _userId!,
      ticketId: widget.ticketId,
      message: text,
    );

    if (!success && mounted) {
      // Remove optimistic message on failure
      setState(() {
        _chatCtrl.messages.removeWhere((m) => m.id == localMsg.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to send message'),
          backgroundColor: Colors.red,
        ),
      );
      _messageController.text = text;
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _socketService.removeListeners();
    _socketService.leaveTicket(widget.ticketId, _userId ?? '');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Column(
          children: [
            const Text(
              "Support Chat",
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            if (widget.subject != null)
              Text(
                widget.subject!,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: Colors.grey.shade700, size: 22),
            onPressed: () async {
              if (_userId != null) {
                await _chatCtrl.fetchMessages(
                    uid: _userId!, ticketId: widget.ticketId);
                setState(() {});
                _scrollToBottom();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF5F6F8),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                child: _initialLoading
                    ? Center(
                        child: CircularProgressIndicator(color: theamcolor),
                      )
                    : _chatCtrl.messages.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.chat_bubble_outline,
                                    size: 48, color: Colors.grey.shade400),
                                const SizedBox(height: 12),
                                Text(
                                  "No messages yet.\nStart the conversation!",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 14,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.all(16),
                            itemCount: _chatCtrl.messages.length,
                            itemBuilder: (context, index) {
                              return _buildMessage(_chatCtrl.messages[index]);
                            },
                          ),
              ),
            ),
          ),

          // Input
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _messageController,
                        decoration: InputDecoration(
                          hintText: "Type a message...",
                          hintStyle: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        maxLines: null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GetBuilder<SupportChatController>(
                    builder: (ctrl) {
                      return InkWell(
                        onTap: ctrl.isSending ? null : _sendMessage,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theamcolor,
                            shape: BoxShape.circle,
                          ),
                          child: ctrl.isSending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.send,
                                  color: Colors.white,
                                  size: 20,
                                ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return "${hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} $period";
  }

  Widget _buildMessage(SupportMessage message) {
    final isMe = message.isFromCustomer;
    final timeStr = _formatTime(message.createdAt);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          // Agent avatar
          if (!isMe) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: theamcolor.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.support_agent_rounded,
                size: 20,
                color: theamcolor,
              ),
            ),
            const SizedBox(width: 8),
          ],

          // Bubble
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isMe)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      message.senderName,
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.7,
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isMe ? theamcolor : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isMe ? 16 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 16),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    message.message,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14,
                      color: isMe ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    timeStr,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 10,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // User avatar
          if (isMe) ...[
            const SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person,
                size: 20,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
