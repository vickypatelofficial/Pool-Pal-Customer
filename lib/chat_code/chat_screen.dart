// ignore_for_file: avoid_print, unused_field, unused_element
// ignore_for_file: prefer_const_constructors, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:provider/provider.dart';
import 'package:get/get.dart';
import 'package:poolpal/api_code/chat_list_api_controller.dart';
import 'package:poolpal/app_screen/home_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/please_wait_widget.dart';
import 'package:poolpal/common_code/config.dart';

import 'package:poolpal/app_screen/map_screen.dart'
    show socket, ensureCustomerSocketConnected;

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _messageController = TextEditingController();
  late final ChatListApiController _chatController;

  bool _isSendingMessage = false;

  // Quick reply options
  final List<String> _quickReplies = [
    'Check ride history',
    'Payment issue',
    'Driver feedback',
  ];

  @override
  void initState() {
    super.initState();
    _chatController = Get.put(ChatListApiController());
    _connectSocketAndLoadChat();
  }

  Future<void> _connectSocketAndLoadChat() async {
    // Ensure the shared socket is connected early and joined to the customer room
    await ensureCustomerSocketConnected();

    _registerChatListeners();
    _loadChatHistory();
  }

  void _registerChatListeners() {
    // Listen for chat events targeting this customer
    socket.off('New_Chat$useridgloable');
    socket.on('New_Chat$useridgloable', (_) {
      _loadChatHistory(background: true);
    });

    // Mirror driver-side event so messages sent from driver rooms also refresh
    final driverRoom = driver_id.toString();
    if (driverRoom.isNotEmpty) {
      socket.off('New_Chat$driverRoom');
      socket.on('New_Chat$driverRoom', (_) {
        _loadChatHistory(background: true);
      });
    }
  }

  Future<void> _loadChatHistory({bool background = false}) async {
    await _chatController.chatlistApi(
      uid: useridgloable.toString(),
      sender_id: useridgloable.toString(),
      recevier_id: driver_id.toString(),
      status: "customer",
      background: background,
    );
  }

  Future<void> _sendMessage([String? quickReply]) async {
    final message = quickReply ?? _messageController.text.trim();
    if (message.isEmpty) return;

    setState(() => _isSendingMessage = true);

    try {
      socket.emit('Send_Chat', {
        'sender_id': useridgloable,
        'recevier_id': driver_id,
        'message': message,
        'status': "customer",
      });

      _messageController.clear();

      // Show message immediately (optimistic update)
      _chatController.addMessageOptimistically(message);

      // Brief delay so server can save, then refresh to get server-confirmed data
      await Future.delayed(const Duration(milliseconds: 400));
      await _loadChatHistory(background: true);

      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });
    } finally {
      if (mounted) {
        setState(() => _isSendingMessage = false);
      }
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Widget _buildHeader() {
    return SafeArea(
      bottom: false,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            bottom: BorderSide(color: Color(0xFFE5E7EB)),
          ),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => Get.back(),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.arrow_back, color: Colors.black),
              ),
            ),
            Expanded(
              child: GetBuilder<ChatListApiController>(
                builder: (controller) {
                  String title = 'Chat';
                  String? profileUrl;

                  if (!controller.isLoading &&
                      controller.chatListApiModel?.userData != null) {
                    final userData = controller.chatListApiModel!.userData!;
                    title =
                        '${userData.firstName ?? ''} ${userData.lastName ?? ''}'
                            .trim();
                    if (title.isEmpty) title = 'Chat';
                    if (userData.profileImage != null &&
                        userData.profileImage!.isNotEmpty) {
                      profileUrl =
                          Config.fullImageUrl(userData.profileImage);
                    }
                  }

                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (profileUrl != null) ...[
                        CircleAvatar(
                          radius: 18,
                          backgroundImage: NetworkImage(profileUrl),
                        ),
                        SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          title,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w500,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            // SizedBox(width: 48), // Balance the back button
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(dynamic message, {String? profileUrl}) {
    final isSentByMe = message.status == 1;
    final bubbleColor =
        isSentByMe ? Color(0xFFE7BA34) : Colors.white;
    final textColor = isSentByMe ? Colors.white : Color(0xFF1F2937);
    final receivedBorderColor = Color(0xFFD1D5DB);

    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment:
            isSentByMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left avatar for received messages
          if (!isSentByMe) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Color(0xFFE5E7EB)),
                image: profileUrl != null
                    ? DecorationImage(
                        image: NetworkImage(profileUrl),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: profileUrl == null
                  ? Icon(Icons.person, size: 20, color: Colors.grey)
                  : null,
            ),
            SizedBox(width: 8),
          ],

          // Message bubble
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isSentByMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.7,
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(isSentByMe ? 16 : 2),
                      topRight: Radius.circular(isSentByMe ? 2 : 16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                    border: isSentByMe
                        ? null
                        : Border.all(color: receivedBorderColor, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    message.message ?? '',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w400,
                      height: 1.5,
                      color: textColor,
                    ),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  message.date ?? '',
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),

          // Right avatar for sent messages
          if (isSentByMe) ...[
            SizedBox(width: 8),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Color(0xFFE5E7EB)),
                color: Color(0xFFE7BA34).withValues(alpha: 0.2),
              ),
              child: Icon(Icons.person, size: 20, color: Color(0xFFE7BA34)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Color(0xFFE5E7EB)),
            ),
            child: Icon(Icons.person, size: 20, color: Colors.grey),
          ),
          SizedBox(width: 8),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(2),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              border: Border.all(color: Color(0xFFF3F4F6)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x0C000000),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDot(0),
                SizedBox(width: 4),
                _buildDot(1),
                SizedBox(width: 4),
                _buildDot(2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDot(int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 600),
      builder: (context, value, child) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: Color(0xFF9CA3AF),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }

  Widget _buildChatList() {
    return GetBuilder<ChatListApiController>(
      builder: (controller) {
        // Only show full-screen spinner on first load (no data yet)
        if (controller.isLoading && controller.chatListApiModel == null) {
          return Center(
            child: PleaseWaitWidget(textColor: Colors.black87),
          );
        }

        final chatList = controller.chatListApiModel?.chatList;
        String? driverProfileUrl;
        if (controller.chatListApiModel?.userData?.profileImage != null &&
            controller.chatListApiModel!.userData!.profileImage!.isNotEmpty) {
          driverProfileUrl =
              Config.fullImageUrl(controller.chatListApiModel!.userData!.profileImage);
        }

        if (chatList == null || chatList.isEmpty) {
          return _buildEmptyState();
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToBottom();
        });

        return ListView.builder(
          controller: _scrollController,
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          itemCount: chatList.length,
          itemBuilder: (context, index) {
            final chatDate = chatList[index];
            return Column(
              children: [
                // Date header
                Container(
                  margin: EdgeInsets.symmetric(vertical: 16),
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    chatDate.date ?? '',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ),
                // Messages
                ...chatDate.chat!.map((message) => _buildMessageBubble(
                      message,
                      profileUrl:
                          message.status != 1 ? driverProfileUrl : null,
                    )),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Color(0xFFF3F4F6),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chat_bubble_outline,
              size: 40,
              color: Color(0xFF9CA3AF),
            ),
          ),
          SizedBox(height: 16),
          Text(
            "No messages yet",
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 18.sp,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1F2937),
            ),
          ),
          SizedBox(height: 8),
          Text(
            "Start a conversation with the driver",
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 14.sp,
              color: Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickReplies() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick replies:',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 14.sp,
              fontWeight: FontWeight.w400,
              color: Color(0xFF4B5563),
            ),
          ),
          SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickReplies.map((reply) {
              return GestureDetector(
                onTap: () => _sendMessage(reply),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(9999),
                    border: Border.all(color: Color(0xFFD1D5DB)),
                  ),
                  child: Text(
                    reply,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF374151),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE5E7EB)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // _buildQuickReplies(),
            // SizedBox(height: 12),
            Row(
              children: [
                // Attachment button
                // GestureDetector(
                //   onTap: () {
                //     // Handle attachment
                //   },
                //   child: Container(
                //     width: 44,
                //     height: 44,
                //     decoration: BoxDecoration(
                //       color: Color(0xFFF3F4F6),
                //       shape: BoxShape.circle,
                //     ),
                //     child: Icon(
                //       Icons.attach_file,
                //       color: Color(0xFF6B7280),
                //       size: 22,
                //     ),
                //   ),
                // ),
                // SizedBox(width: 12),
                // Text input
                Expanded(
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: Color(0xFFE5E7EB)),
                    ),
                    child: TextField(
                      controller: _messageController,
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        fontSize: 14.sp,
                        color: Color(0xFF1F2937),
                      ),
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 14.sp,
                          color: Color(0xFF9CA3AF),
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                ),
                SizedBox(width: 12),
                // Send button
                GestureDetector(
                  onTap: _isSendingMessage ? null : () => _sendMessage(),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Color(0xFFE7BA34),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0xFFE7BA34).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.send,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  ColorNotifier notifier = ColorNotifier();

  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);

    return Scaffold(
      backgroundColor: Color(0xFFE9EBEF),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(kToolbarHeight + MediaQuery.of(context).padding.top),
        child: _buildHeader(),
      ),
      body: Column(
        children: [
          Expanded(
            child: _buildChatList(),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  @override
  void dispose() {
    // Only remove the chat listener — do NOT disconnect the global socket
    socket.off('New_Chat$useridgloable');
    socket.off('New_Chat${driver_id.toString()}');
    Get.delete<ChatListApiController>();
    _scrollController.dispose();
    _messageController.dispose();
    super.dispose();
  }
}
