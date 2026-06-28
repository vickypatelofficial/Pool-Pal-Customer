 import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
import '../utills/app_fonts.dart';
 
import 'package:google_fonts/google_fonts.dart' hide Config;

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textEditingController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        title: Text(
          'Suresh Kumar',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.black, fontSize: 18),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              'July 28, 2025',
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey[600], fontSize: 13),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: <Widget>[
                _buildDriverMessage('Your trip has started', '5:30 PM'),
                _buildDriverMessage('Your captain arrives shortly', '5:30 PM'),
                _buildTypingIndicator(),
                _buildUserMessage('Ohh okay', '5:32 PM'),
              ],
            ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildDriverMessage(String message, String time) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        decoration: const BoxDecoration(
          color: Color(0xFFEEF0FA),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(12),
            bottomRight: Radius.circular(12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: Text(
                message,
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.black, fontSize: 15),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              time,
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey[600], fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 4.0, top: 4.0, bottom: 8.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('•••', style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey, fontSize: 18)),
            const SizedBox(width: 4),
            Text('typing', style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildUserMessage(String message, String time) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8.0, top: 20.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        decoration: const BoxDecoration(
          color: Color(0xFFF0F1F6),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(12),
            bottomLeft: Radius.circular(12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: Text(
                message,
                style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.black, fontSize: 15),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              time,
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,color: Colors.grey[600], fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      color: Colors.white,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F1F6),
                borderRadius: BorderRadius.circular(30.0),
              ),
              child: TextField(
                controller: _textEditingController,
                decoration: const InputDecoration(
                  hintText: 'Say something',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 16.0),
                ),
                onSubmitted: (text) {
                  // Handle message sending
                },
              ),
            ),
          ),
          const SizedBox(width: 8.0),
          GestureDetector(
            onTap: () {
              // Handle send button press
            },
            child: const Icon(
              Icons.send,
              color: Color(0xFF5E6D88),
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  

  

  

  

  @override
  void dispose() {
    _textEditingController.dispose();
    super.dispose();
  }
}
