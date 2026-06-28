import 'package:flutter/material.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:poolpal/common_code/colore_screen.dart';

// NotificationScreen is a StatefulWidget to manage the state of the toggle switch.
class NewNotificationScreen extends StatefulWidget {
  const NewNotificationScreen({super.key});

  @override
  State<NewNotificationScreen> createState() => _NewNotificationScreenState();
}

// _NotificationScreenState manages the state for the NotificationScreen.
class _NewNotificationScreenState extends State<NewNotificationScreen> {
  // Boolean variable to control the state of the push notifications toggle.
  bool _pushNotificationsEnabled = true; // Initial state: enabled

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            color: Colors.black,
          ), // iOS-style back arrow icon
          onPressed: () {
            // Navigator.pop(context) is used to go back to the previous screen.
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Notification',
          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ), // Title displayed in the AppBar
        centerTitle:
            false, // Aligns the title to the left (default for iOS, but explicit here)
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Column(
          // Using Column to arrange widgets vertically.
          children: [
            Container(
              // Container for the "Push Notifications" row, providing styling.
              decoration: BoxDecoration(
                color: Color(0xFFEFF3FF).withOpacity(
                    0.05), // Light blue background with some transparency
                borderRadius: BorderRadius.circular(
                    10.0), // Rounded corners for the container
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
              child: Row(
                // Row to arrange the text and the switch horizontally.
                mainAxisAlignment: MainAxisAlignment
                    .spaceBetween, // Distributes space between children
                children: [
                  Expanded(
                    // Expanded widget ensures the text takes available space.
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment
                          .start, // Aligns text to the start (left)
                      children: [
                        Text(
                          'Push Notifications', // Main title for the notification setting
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(
                            height:
                                4.0), // Small vertical space between title and subtitle
                        Text(
                          'Keep it on, if you want to receive notifications', // Subtitle/description
                          style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Transform.scale(
                    scale: 0.8,
                    child: Switch(
                      value: _pushNotificationsEnabled,
                      onChanged: (bool value) {
                        setState(() {
                          _pushNotificationsEnabled = value;
                        });
                      },
                      activeColor: theamcolor,
                      inactiveThumbColor: Colors.grey,
                      inactiveTrackColor: Colors.grey.withOpacity(0.3),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
