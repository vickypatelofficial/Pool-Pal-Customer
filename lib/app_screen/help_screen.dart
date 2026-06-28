import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/common_code/colore_screen.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            color: Colors.black,
            size: 16,
          ),
          onPressed: () {
            // Handle back button press
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Help',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              height: 70.h,
            ),
            Text(
              "Got a question or facing an issue? Our support team is available 24×7 to assist you with anything — from ride concerns to payments, deliveries, or app troubles.",
              style:
                  TextStyle(
                      fontFamily: AppFonts.fontFamily,fontSize: 12.sp, ),
                  textAlign: TextAlign.center,
            ),
            SizedBox(height: 56.0),
            Text(
              "Choose how you'd like to reach us:",
              style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 30.0),
            // Live Chat Option
            Center(
              child: Column(
                children: [
                  // Placeholder for chat bubble image. Replace with your asset.
                  // For example: Image.asset('assets/images/chat_bubble.png', height: 60, width: 60),
                  Image.asset(
                    "assets/images/message.png",
                    width: 110,
                    height: 73,
                  ),
                  SizedBox(height: 10.0),
                  Text(
                    "Get instant help through live chat",
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                        fontSize: 14.0, color: Colors.grey[700]),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 15.0),
                  _buildGradientButton(
                    context: context,
                    icon: Icons.chat,
                    label: "Chat with us",
                    onPressed: () {
                      // Handle chat button press
                      print("Chat with us pressed");
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: 51.0),
            // Call Option
            Center(
              child: Column(
                children: [
                  Image.asset(
                    'assets/images/call_us.png',
                    height: 73,
                    width: 110,
                  ),
                  SizedBox(height: 10.0),
                  Text(
                    "Speak directly with our support team",
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                        fontSize: 14.0, color: Colors.grey[700]),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 15.0),
                  _buildGradientButton(
                    context: context,
                    icon: Icons.call,
                    label: "Call Us",
                    onPressed: () {
                      // Handle call button press
                      print("Call Us pressed");
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGradientButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        // gradient: LinearGradient(
        //   colors: [
        //     Color(0xFF193599), // Darker blue
        //     Color(0xFF94A6E6), // Lighter blue
        //   ],
        //   begin: Alignment.topLeft,
        //   end: Alignment.bottomRight,
        // ),
        color: theamcolor,
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            spreadRadius: 2,
            blurRadius: 5,
            offset: Offset(0, 3), // changes position of shadow
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(30.0),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: Colors.white,
                ),
                SizedBox(width: 8.0),
                Text(
                  label,
                  style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                    color: Colors.white,
                    fontSize: 16.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
